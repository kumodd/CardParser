/// Utility to normalize raw OCR text by correcting common character
/// substitution errors and standardizing whitespace.
class OcrNormalizer {
  OcrNormalizer._();

  /// Normalizes [rawText] from OCR output:
  /// - Converts to uppercase
  /// - Replaces common OCR character mistakes (O→0, I→1, l→1, S→5, B→8)
  /// - Collapses duplicate whitespace
  /// - Removes unsupported/control characters
  static String normalize(String rawText) {
    String text = rawText.toUpperCase();

    // Common OCR character substitutions
    // Note: We apply these selectively in context; a blanket replace
    // could corrupt real letter-only words. Applied here for digit regions.
    text = _replaceOcrErrors(text);

    // Collapse multiple spaces/newlines
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'\n{2,}'), '\n');

    // Remove non-printable/control characters
    text = text.replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');

    return text.trim();
  }

  /// Applies OCR character corrections only to digit-like regions
  /// to avoid corrupting pure-text fields (names, bank names).
  static String _replaceOcrErrors(String text) {
    final buffer = StringBuffer();
    final lines = text.split('\n');

    for (final line in lines) {
      // If a line looks numeric (contains digits interspersed with OCR noise),
      // apply substitutions. Otherwise, keep original.
      if (_looksNumericLine(line)) {
        buffer.writeln(_applyDigitSubstitutions(line));
      } else {
        buffer.writeln(line);
      }
    }

    return buffer.toString();
  }

  /// Returns true if the line is predominantly numeric characters.
  /// Threshold: less than 30% of stripped characters are non-digit-like letters.
  /// (Tighter than 40% to reduce false positives on mixed name+number lines.)
  static bool _looksNumericLine(String line) {
    final stripped = line.replaceAll(' ', '').replaceAll('-', '');
    if (stripped.isEmpty) return false;
    final digitLike = stripped.replaceAll(RegExp(r'[0-9OIBS]'), '');
    return digitLike.length < stripped.length * 0.3;
  }

  /// Replaces known OCR digit errors.
  static String _applyDigitSubstitutions(String text) {
    return text
        .replaceAll('O', '0')
        .replaceAll('I', '1')
        .replaceAll('l', '1')
        .replaceAll('S', '5')
        .replaceAll('B', '8');
  }

  /// Returns a normalized version suitable for digit extraction only
  /// (aggressively substitutes OCR errors — use for card/account parsing).
  static String normalizeForDigits(String rawText) {
    String text = rawText.toUpperCase();
    text = _applyDigitSubstitutions(text);
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');
    return text.trim();
  }
}
