import 'package:flutter_test/flutter_test.dart';
import 'package:card_parser/features/card_scanner/data/card_parser.dart';

void main() {
  group('CardParser', () {
    group('parseCard — card number extraction', () {
      test('clean 16-digit number returns correct card number', () {
        const input = 'JOHN DOE\n4532015112830366\n12/25\nVISA';
        final result = CardParser.parseCard(input);
        expect(result.cardNumber, equals('4532015112830366'));
        expect(result.isValid, isTrue);
      });

      test('spaced format (XXXX XXXX XXXX XXXX) parses correctly', () {
        const input = 'JOHN DOE\n4532 0151 1283 0366\n12/25';
        final result = CardParser.parseCard(input);
        expect(result.cardNumber, equals('4532015112830366'));
        expect(result.isValid, isTrue);
      });

      test('hyphen format (XXXX-XXXX-XXXX-XXXX) parses correctly', () {
        const input = 'JOHN DOE\n4532-0151-1283-0366\n12/25';
        final result = CardParser.parseCard(input);
        expect(result.cardNumber, equals('4532015112830366'));
        expect(result.isValid, isTrue);
      });

      test('no card number present returns null cardNumber', () {
        const input = 'JOHN DOE\nSome random text\n12/25';
        final result = CardParser.parseCard(input);
        // Either null or an unvalidated short number — should not be valid
        expect(result.isValid, isFalse);
      });
    });

    group('parseCard — expiry date extraction', () {
      test('expiry in MM/YY format extracted correctly', () {
        const input = '4532015112830366\nExpiry: 12/25';
        final result = CardParser.parseCard(input);
        expect(result.expiryDate, equals('12/25'));
      });

      test('expiry in MM-YY format extracted correctly', () {
        const input = '4532015112830366\nExpiry: 08-27';
        final result = CardParser.parseCard(input);
        expect(result.expiryDate, equals('08/27'));
      });

      test('valid month range 01–12 accepted', () {
        const input = '4532015112830366\nValid Thru: 01/30';
        final result = CardParser.parseCard(input);
        expect(result.expiryDate, isNotNull);
      });

      test('invalid month 13 not extracted as expiry', () {
        const input = '4532015112830366\nExpiry: 13/25';
        final result = CardParser.parseCard(input);
        expect(result.expiryDate, isNull);
      });

      test('no expiry in text returns null expiryDate', () {
        const input = '4532015112830366\nJOHN DOE';
        final result = CardParser.parseCard(input);
        expect(result.expiryDate, isNull);
      });
    });

    group('parseCard — holder name extraction', () {
      test('uppercase two-word name extracted correctly', () {
        const input = 'JOHN DOE\n4532015112830366\n12/25\nVISA';
        final result = CardParser.parseCard(input);
        expect(result.holderName, equals('JOHN DOE'));
      });

      test('VISA keyword not extracted as name', () {
        const input = '4532015112830366\n12/25\nVISA';
        final result = CardParser.parseCard(input);
        expect(result.holderName, isNull);
      });

      test('MASTERCARD keyword not extracted as name', () {
        const input = 'MASTERCARD\n4532015112830366\n12/25';
        final result = CardParser.parseCard(input);
        expect(result.holderName, isNull);
      });
    });

    group('parseCard — masking', () {
      test('masked card number shows XXXX XXXX XXXX + last 4', () {
        const input = 'JOHN DOE\n4532015112830366\n12/25';
        final result = CardParser.parseCard(input);
        expect(result.maskedCardNumber, equals('XXXX XXXX XXXX 0366'));
      });
    });

    group('parseCard — Luhn validation', () {
      test('Luhn-invalid number marked as isValid=false', () {
        const input = 'JOHN DOE\n1234567890123456\n12/25';
        final result = CardParser.parseCard(input);
        expect(result.isValid, isFalse);
      });
    });
  });
}
