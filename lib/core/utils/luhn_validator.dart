/// Manually implemented Luhn algorithm for credit/debit card validation.
///
/// Algorithm steps:
/// 1. Traverse digits right-to-left.
/// 2. Double every second digit (from the right, starting at index 1).
/// 3. If the doubled value > 9, subtract 9.
/// 4. Sum all digits.
/// 5. Valid if sum % 10 == 0.
class LuhnValidator {
  LuhnValidator._();

  /// Returns true if [cardNumber] passes the Luhn check.
  /// [cardNumber] should contain only digits (no spaces or hyphens).
  static bool isValidCard(String cardNumber) {
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty || digits.length < 13 || digits.length > 19) {
      return false;
    }

    int sum = 0;
    bool alternate = false;

    // Traverse from right to left
    for (int i = digits.length - 1; i >= 0; i--) {
      int digit = int.parse(digits[i]);

      if (alternate) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }

      sum += digit;
      alternate = !alternate;
    }

    return sum % 10 == 0;
  }
}
