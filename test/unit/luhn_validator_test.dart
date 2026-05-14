import 'package:flutter_test/flutter_test.dart';
import 'package:card_parser/core/utils/luhn_validator.dart';

void main() {
  group('LuhnValidator', () {
    group('isValidCard — known valid numbers', () {
      test('valid Visa card number returns true', () {
        // Standard Luhn-valid Visa test number
        expect(LuhnValidator.isValidCard('4532015112830366'), isTrue);
      });

      test('valid Mastercard number returns true', () {
        expect(LuhnValidator.isValidCard('5425233430109903'), isTrue);
      });

      test('valid Amex number returns true', () {
        // 378282246310005 is a standard Amex test number (Luhn-valid)
        expect(LuhnValidator.isValidCard('378282246310005'), isTrue);
      });

      test('valid number with spaces returns true', () {
        expect(LuhnValidator.isValidCard('4532 0151 1283 0366'), isTrue);
      });

      test('valid number with hyphens returns true', () {
        expect(LuhnValidator.isValidCard('4532-0151-1283-0366'), isTrue);
      });
    });

    group('isValidCard — known invalid numbers', () {
      test('invalid card number returns false', () {
        expect(LuhnValidator.isValidCard('1234567890123456'), isFalse);
      });

      test('all zeros is mathematically Luhn-valid (sum=0)', () {
        // 16 zeros: sum=0, 0%10=0 — technically passes Luhn
        expect(LuhnValidator.isValidCard('0000000000000000'), isTrue);
      });

      test('invalid card number 1111111111111116 returns false', () {
        expect(LuhnValidator.isValidCard('1111111111111116'), isFalse);
      });

      test('sequential digits returns false', () {
        expect(LuhnValidator.isValidCard('1234567890123456'), isFalse);
      });
    });

    group('isValidCard — edge cases', () {
      test('empty string returns false', () {
        expect(LuhnValidator.isValidCard(''), isFalse);
      });

      test('non-digit characters only returns false', () {
        expect(LuhnValidator.isValidCard('ABCDEFGHIJKLMNOP'), isFalse);
      });

      test('too short (< 13 digits) returns false', () {
        expect(LuhnValidator.isValidCard('123456789012'), isFalse);
      });

      test('too long (> 19 digits) returns false', () {
        expect(LuhnValidator.isValidCard('12345678901234567890'), isFalse);
      });

      test('single digit returns false', () {
        expect(LuhnValidator.isValidCard('0'), isFalse);
      });
    });
  });
}
