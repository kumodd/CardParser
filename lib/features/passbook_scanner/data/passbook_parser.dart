import '../domain/models/bank_details.dart';
import '../../../../core/utils/ocr_normalizer.dart';
import '../../../../core/constants/regex_patterns.dart';

/// Custom passbook parser that extracts structured [BankDetails] from raw OCR text.
///
/// Parsing strategy:
/// 1. Extract IFSC from raw uppercase text BEFORE any normalization
///    (prevents digit substitutions like S→5 from corrupting the IFSC code).
/// 2. Run standard normalization for account number & name extraction.
/// 3. Try the raw uppercase text as a second pass for account number,
///    in case normalization altered a number sequence.
/// 4. Detect account number: labeled search first, then heuristic fallback.
/// 5. Detect name: label-anchored search first, then best-candidate scan.
class PassbookParser {
  PassbookParser._();

  // Labels that precede an account number in passbooks
  static const _accountLabels = [
    'A/C', 'AC', 'ACCOUNT', 'ACCT', 'A/C NO', 'AC NO',
    'A/C NUMBER', 'ACCOUNT NO', 'ACCOUNT NUMBER', 'ACC NO',
  ];

  // Labels that precede a name in passbooks
  static const _nameLabels = [
    'NAME', 'CUSTOMER', 'ACCOUNT HOLDER', 'HOLDER',
    'MR', 'MRS', 'MS', 'SRI', 'SMT', 'SHRI',
    'ACCOUNT NAME', 'A/C NAME',
  ];

  // Bank / document keywords to exclude from name extraction
  static const _bankKeywords = {
    'BANK', 'STATE', 'BRANCH', 'IFSC', 'MICR',
    'SBI', 'HDFC', 'ICICI', 'AXIS', 'PNB', 'BOB',
    'UNION', 'CANARA', 'KOTAK', 'YES', 'IDBI',
    'FEDERAL', 'LIMITED', 'LTD', 'PASSBOOK',
    'SAVINGS', 'CURRENT', 'BALANCE', 'DATE',
    'AMOUNT', 'DEPOSIT', 'WITHDRAW', 'CHEQUE',
    'TRANSACTION', 'PARTICULARS', 'DEBIT', 'CREDIT',
    'OPENING', 'CLOSING', 'INTEREST', 'NOMINEE',
    'ADDRESS', 'MOBILE', 'EMAIL',
  };

  // ─────────────────────────────────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────────────────────────────────

  /// Parses [rawText] from OCR and returns [BankDetails].
  static BankDetails parsePassbook(String rawText) {
    final rawUpper = rawText.toUpperCase();

    // IFSC: extract from raw text BEFORE normalization
    // (normalization would convert S→5, corrupting e.g. SBIN → 5B1N)
    final ifsc = _extractIfsc(rawUpper);

    // Standard normalized text for account number and name
    final normalized = OcrNormalizer.normalize(rawText);
    final normLines = normalized.split('\n').map((l) => l.trim()).toList();

    // Also try raw lines as fallback (some passbooks have clean OCR output)
    final rawLines = rawUpper.split('\n').map((l) => l.trim()).toList();

    // Account number — try normalized first, then raw
    String? accountNumber = _extractAccountNumber(normLines, ifsc);
    accountNumber ??= _extractAccountNumber(rawLines, ifsc);

    // Name — try normalized first, then raw
    String? name = _extractAccountHolderName(normLines);
    name ??= _extractAccountHolderName(rawLines);

    return BankDetails(
      accountHolderName: name,
      accountNumber: accountNumber,
      ifscCode: ifsc,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // IFSC Extraction
  // ─────────────────────────────────────────────────────────────────────────

  static String? _extractIfsc(String text) {
    // Search line by line — prefer a clean match on its own line
    for (final line in text.split('\n')) {
      final match = RegexPatterns.ifsc.firstMatch(line.trim());
      if (match != null) return match.group(0);
    }
    // Fallback: search the full text
    return RegexPatterns.ifsc.firstMatch(text)?.group(0);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Account Number Extraction
  // ─────────────────────────────────────────────────────────────────────────

  static String? _extractAccountNumber(List<String> lines, String? ifsc) {
    // Strategy 1: Look for a labeled line (e.g. "A/C NO: 1234567890")
    for (int i = 0; i < lines.length; i++) {
      final upperLine = lines[i].toUpperCase();

      for (final label in _accountLabels) {
        if (upperLine.contains(label)) {
          // Try extracting number from same line (after the label)
          final number = _extractNumberFromLine(lines[i], ifsc);
          if (number != null) return number;

          // Try the very next line
          if (i + 1 < lines.length) {
            final next = _extractNumberFromLine(lines[i + 1], ifsc);
            if (next != null) return next;
          }
        }
      }
    }

    // Strategy 2: Heuristic — find all plausible numeric sequences
    final candidates = <String>[];
    for (final line in lines) {
      for (final match in RegexPatterns.numericSequence.allMatches(line)) {
        final number = match.group(0)!;
        if (_isValidAccountNumber(number, ifsc)) {
          candidates.add(number);
        }
      }
    }

    if (candidates.isEmpty) return null;

    // Prefer 11–16 digit numbers (most common for Indian bank accounts)
    candidates.sort((a, b) {
      final aScore = (a.length >= 11 && a.length <= 16) ? 0 : 1;
      final bScore = (b.length >= 11 && b.length <= 16) ? 0 : 1;
      return aScore.compareTo(bScore);
    });

    return candidates.first;
  }

  static String? _extractNumberFromLine(String line, String? ifsc) {
    for (final match in RegexPatterns.numericSequence.allMatches(line)) {
      final number = match.group(0)!;
      if (_isValidAccountNumber(number, ifsc)) return number;
    }
    return null;
  }

  static bool _isValidAccountNumber(String number, String? ifsc) {
    // Exclude Indian mobile numbers (start with 6–9, 10 digits)
    if (RegexPatterns.phoneNumber.hasMatch(number)) return false;
    // Exclude if this is the IFSC digit portion
    if (ifsc != null && ifsc.contains(number)) return false;
    // Indian bank account numbers: 9–18 digits
    return number.length >= 9 && number.length <= 18;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Account Holder Name Extraction
  // ─────────────────────────────────────────────────────────────────────────

  static String? _extractAccountHolderName(List<String> lines) {
    // Strategy 1: Search near name labels
    for (int i = 0; i < lines.length; i++) {
      final upperLine = lines[i].toUpperCase();

      for (final label in _nameLabels) {
        if (upperLine.contains(label)) {
          // Try extracting name from the same line (after the label)
          final name = _extractNameAfterLabel(lines[i], label);
          if (name != null) return name;

          // Try the next line
          if (i + 1 < lines.length) {
            final next = _candidateName(lines[i + 1]);
            if (next != null) return next;
          }
        }
      }
    }

    // Strategy 2: Score all lines and return best candidate
    // (longer name = more specific = preferred)
    String? best;
    for (final line in lines) {
      final candidate = _candidateName(line);
      if (candidate == null) continue;
      if (best == null ||
          candidate.split(' ').where((w) => w.isNotEmpty).length >
              best.split(' ').where((w) => w.isNotEmpty).length) {
        best = candidate;
      }
    }
    return best;
  }

  static String? _extractNameAfterLabel(String line, String label) {
    final idx = line.toUpperCase().indexOf(label);
    if (idx == -1) return null;
    final afterLabel = line.substring(idx + label.length).trim();
    final cleaned = afterLabel.replaceFirst(RegExp(r'^[:\-\s]+'), '').trim();
    return _candidateName(cleaned);
  }

  static String? _candidateName(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    // Must be all uppercase letters, spaces, and optional periods
    if (!RegExp(r'^[A-Z\s\.]+$').hasMatch(trimmed)) return null;

    // Must not contain any digit
    if (trimmed.contains(RegExp(r'\d'))) return null;

    final words = trimmed.split(' ').where((w) => w.isNotEmpty).toList();
    // Must have at least 2 words (first + last name)
    if (words.length < 2) return null;

    // Exclude bank/document keywords
    if (words.any((w) => _bankKeywords.contains(w))) return null;

    // Each word should be at least 2 characters
    if (words.any((w) => w.length < 2)) return null;

    // Require at least one word with 3+ chars (avoids noise like "A B C")
    if (!words.any((w) => w.length >= 3)) return null;

    return trimmed;
  }
}
