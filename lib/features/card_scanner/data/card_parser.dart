import '../domain/models/card_details.dart';
import '../../../../core/utils/ocr_normalizer.dart';
import '../../../../core/utils/luhn_validator.dart';
import '../../../../core/constants/regex_patterns.dart';

/// Custom card parser that extracts structured [CardDetails] from raw OCR text.
///
/// Parsing strategy:
/// 1. Normalize OCR text (standard pass — selective digit substitution).
/// 2. Run a dedicated digit-normalised pass for card-number extraction.
/// 3. Also try stitching adjacent 4-digit groups (OCR sometimes splits number
///    across lines) and dot-separated formats.
/// 4. Validate each candidate with Luhn — take first valid one.
///    If none pass Luhn, fall back to standard-normalized text before giving up.
/// 5. Extract expiry date (with fallback scan).
/// 6. Heuristically extract card holder name.
class CardParser {
  CardParser._();

  static const _excludedKeywords = {
    'VISA', 'MASTERCARD', 'MASTER', 'RUPAY', 'AMEX', 'AMERICAN',
    'EXPRESS', 'DISCOVER', 'DINERS', 'JCB', 'BANK', 'DEBIT',
    'CREDIT', 'VALID', 'THRU', 'EXPIRES', 'MEMBER', 'SINCE',
    'PLATINUM', 'GOLD', 'CLASSIC', 'SIGNATURE', 'WORLD', 'INFINITE',
    'CONTACTLESS', 'CARD', 'ACCOUNT', 'STATE', 'UNION', 'FEDERAL',
    'NATIONAL', 'INTERNATIONAL', 'LIMITED', 'PRIVATE', 'SAVINGS',
    'CURRENT',
  };

  // ─────────────────────────────────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────────────────────────────────

  /// Parses [rawText] from OCR and returns [CardDetails].
  static CardDetails parseCard(String rawText) {
    // Standard normalisation: selective digit substitution line-by-line
    final normalized = OcrNormalizer.normalize(rawText);

    // Aggressive digit normalisation: substitute everywhere (for card number)
    final forDigits = OcrNormalizer.normalizeForDigits(rawText);

    // Stitched variant: join adjacent 4-digit OCR groups into one line
    final stitched = _stitchDigitGroups(forDigits);

    // --- Card number: try multiple text variants ---
    _CardResult result = _extractCardNumber(forDigits);

    // Pass 2: try the stitched version (handles newline-split groups)
    if (!result.luhnValid || result.rawDigits == null) {
      final r2 = _extractCardNumber(stitched);
      if (r2.luhnValid) result = r2;
    }

    // Pass 3: try standard-normalized (less aggressive substitution)
    if (!result.luhnValid || result.rawDigits == null) {
      final r3 = _extractCardNumber(normalized);
      if (r3.luhnValid) result = r3;
    }

    // Pass 4: try raw text entirely (some cards have clean OCR)
    if (!result.luhnValid || result.rawDigits == null) {
      final r4 = _extractCardNumber(rawText.toUpperCase());
      if (r4.luhnValid) result = r4;
      else if (result.rawDigits == null && r4.rawDigits != null) {
        result = r4; // at least take something
      }
    }

    // --- Expiry (standard-normalized to preserve MM/YY format) ---
    final expiry = _extractExpiry(normalized) ?? _extractExpiry(rawText.toUpperCase());

    // --- Holder name (standard-normalized, skip card number line) ---
    final name = _extractHolderName(normalized, result.rawDigits);

    return CardDetails(
      cardNumber: result.rawDigits,
      expiryDate: expiry,
      holderName: name,
      isValid: result.luhnValid,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Digit-group stitching
  // ─────────────────────────────────────────────────────────────────────────

  /// OCR sometimes splits a 16-digit card number across lines as:
  ///   "4532"
  ///   "0151"
  ///   "1283"
  ///   "0366"
  ///
  /// This method concatenates consecutive 4-digit-only lines into one line.
  static String _stitchDigitGroups(String text) {
    final lines = text.split('\n');
    final output = <String>[];
    String accumulator = '';

    for (final line in lines) {
      final trimmed = line.trim().replaceAll(RegExp(r'[ \-\.]'), '');
      if (RegExp(r'^\d{4}$').hasMatch(trimmed)) {
        accumulator += trimmed;
      } else {
        if (accumulator.isNotEmpty) {
          output.add(accumulator);
          accumulator = '';
        }
        output.add(line);
      }
    }
    if (accumulator.isNotEmpty) output.add(accumulator);

    return output.join('\n');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Card Number Extraction
  // ─────────────────────────────────────────────────────────────────────────

  static _CardResult _extractCardNumber(String text) {
    final candidates = <_Candidate>[];

    for (final match in RegexPatterns.cardNumber.allMatches(text)) {
      final raw = match.group(0)!;
      // Strip all separators (space, hyphen, dot) to get pure digits
      final digits = raw.replaceAll(RegExp(r'[ \-\.]'), '');

      // Only keep if result is actually all digits (guard against OCR noise)
      if (digits.length >= 13 &&
          digits.length <= 19 &&
          !RegExp(r'[^0-9]').hasMatch(digits)) {
        candidates.add(_Candidate(
          digits: digits,
          luhn: LuhnValidator.isValidCard(digits),
        ));
      }
    }

    if (candidates.isEmpty) {
      return const _CardResult(rawDigits: null, luhnValid: false);
    }

    // Rank: Luhn-valid first, then prefer 16-digit length
    candidates.sort((a, b) {
      if (a.luhn != b.luhn) return a.luhn ? -1 : 1;
      final aScore = a.digits.length == 16 ? 0 : 1;
      final bScore = b.digits.length == 16 ? 0 : 1;
      return aScore.compareTo(bScore);
    });

    final best = candidates.first;
    return _CardResult(rawDigits: best.digits, luhnValid: best.luhn);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Expiry Date Extraction
  // ─────────────────────────────────────────────────────────────────────────

  static String? _extractExpiry(String text) {
    // Must have / or - separator; must not touch adjacent digits
    final pattern = RegExp(r'(?<!\d)(0[1-9]|1[0-2])[\/\-](\d{2})(?!\d)');

    // Preferred: search line by line, skip pure-digit card-number lines
    for (final line in text.split('\n')) {
      if (RegExp(r'^[\d\s\-\.]+$').hasMatch(line.trim())) continue;
      final m = pattern.firstMatch(line);
      if (m != null) return '${m.group(1)}/${m.group(2)}';
    }

    // Fallback: search entire text
    final m = pattern.firstMatch(text);
    if (m != null) return '${m.group(1)}/${m.group(2)}';

    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Holder Name Extraction
  // ─────────────────────────────────────────────────────────────────────────

  static String? _extractHolderName(String text, String? cardNumber) {
    final lines = text.split('\n');
    String? bestCandidate;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // Skip lines containing the card number digits
      if (cardNumber != null) {
        final digitsOnLine = trimmed.replaceAll(RegExp(r'[\s\-\.]'), '');
        if (digitsOnLine.contains(cardNumber)) continue;
      }

      // Skip purely numeric lines
      if (RegexPatterns.purelyNumeric.hasMatch(trimmed)) continue;

      // Skip any line that has a digit (expiry, phone, account numbers, etc.)
      if (trimmed.contains(RegExp(r'\d'))) continue;

      // Must be all uppercase letters, spaces, and optional periods
      if (!RegExp(r'^[A-Z\s\.]+$').hasMatch(trimmed)) continue;

      // Must have at least 2 space-separated words (first + last name minimum)
      final words = trimmed.split(' ').where((w) => w.isNotEmpty).toList();
      if (words.length < 2) continue;

      // Skip if any word is an excluded bank/card keyword
      if (words.any((w) => _excludedKeywords.contains(w))) continue;

      // Prefer longer names (more words = more likely a real full name)
      if (bestCandidate == null ||
          words.length >
              bestCandidate.split(' ').where((w) => w.isNotEmpty).length) {
        bestCandidate = trimmed;
      }
    }

    return bestCandidate;
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Internal helpers
// ─────────────────────────────────────────────────────────────────────────

class _CardResult {
  final String? rawDigits;
  final bool luhnValid;
  const _CardResult({required this.rawDigits, required this.luhnValid});
}

class _Candidate {
  final String digits;
  final bool luhn;
  const _Candidate({required this.digits, required this.luhn});
}
