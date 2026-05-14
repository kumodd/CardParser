/// Centralized regex patterns used by parsers.
class RegexPatterns {
  RegexPatterns._();

  /// Matches potential card number sequences (13–19 digits).
  ///
  /// Changes from previous version:
  /// - Uses `(?<!\d)` / `(?!\d)` lookaheads instead of `\b` word-boundary.
  ///   `\b` fails between a digit and a dot/slash (e.g. "4532.0151.1283.0366").
  /// - Allows dot `.` as a separator in addition to space and hyphen.
  ///   Some printers/OCR engines emit dots between groups.
  /// - Still requires the sequence to not be adjacent to more digits.
  static final RegExp cardNumber = RegExp(
    r'(?<!\d)\d(?:[ \-\.]?\d){12,18}(?!\d)',
  );

  /// Matches card expiry in MM/YY or MM-YY format.
  /// Does NOT require a separator so "1225" can still match if needed,
  /// but the parser code enforces separator presence for precision.
  static final RegExp expiry = RegExp(
    r'(0[1-9]|1[0-2])[\/\-](\d{2})',
  );

  /// Matches a valid IFSC code: 4 alpha + 0 + 6 alphanumeric.
  static final RegExp ifsc = RegExp(r'[A-Z]{4}0[A-Z0-9]{6}');

  /// Matches a standalone numeric sequence (for account number candidates).
  static final RegExp numericSequence = RegExp(r'(?<!\d)\d{9,18}(?!\d)');

  /// Matches phone numbers to exclude from account number detection.
  static final RegExp phoneNumber = RegExp(r'(?<!\d)[6-9]\d{9}(?!\d)');

  /// Matches a line that is purely numeric (to exclude from name extraction).
  static final RegExp purelyNumeric = RegExp(r'^\d+$');

  /// Matches a word composed of only uppercase letters (and spaces).
  static final RegExp uppercaseWord = RegExp(r'^[A-Z][A-Z\s]+$');
}
