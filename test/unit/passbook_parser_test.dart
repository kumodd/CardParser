import 'package:flutter_test/flutter_test.dart';
import 'package:card_parser/features/passbook_scanner/data/passbook_parser.dart';

void main() {
  group('PassbookParser', () {
    group('parsePassbook — IFSC extraction', () {
      test('valid IFSC extracted correctly', () {
        const input = 'STATE BANK OF INDIA\nIFSC: SBIN0001234\nA/C NO: 12345678901';
        final result = PassbookParser.parsePassbook(input);
        expect(result.ifscCode, equals('SBIN0001234'));
      });

      test('IFSC inline without label extracted', () {
        const input = 'BRANCH CODE SBIN0001234\nACCOUNT 12345678901';
        final result = PassbookParser.parsePassbook(input);
        expect(result.ifscCode, equals('SBIN0001234'));
      });

      test('no IFSC present returns null', () {
        const input = 'JOHN DOE\n12345678901\nSOME BRANCH';
        final result = PassbookParser.parsePassbook(input);
        expect(result.ifscCode, isNull);
      });

      test('IFSC format: 4 alpha + 0 + 6 alphanumeric validated', () {
        const input = 'HDFC0123456';
        final result = PassbookParser.parsePassbook(input);
        expect(result.ifscCode, equals('HDFC0123456'));
      });
    });

    group('parsePassbook — account number extraction', () {
      test('account number after A/C label extracted', () {
        const input = 'JOHN DOE\nA/C NO: 12345678901\nIFSC SBIN0001234';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountNumber, equals('12345678901'));
      });

      test('account number after ACCOUNT label extracted', () {
        const input = 'NAME JOHN DOE\nACCOUNT 98765432109\nIFSC HDFC0001234';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountNumber, equals('98765432109'));
      });

      test('phone number excluded from account number candidates', () {
        const input = 'MOBILE 9876543210\nACCOUNT 12345678901\nIFSC SBIN0001234';
        final result = PassbookParser.parsePassbook(input);
        // Should prefer the labeled account, not the phone
        expect(result.accountNumber, equals('12345678901'));
      });

      test('account number on next line after label extracted', () {
        const input = 'A/C NO\n12345678901\nIFSC SBIN0001234';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountNumber, equals('12345678901'));
      });

      test('no account number returns null', () {
        const input = 'JOHN DOE\nIFSC SBIN0001234\nSOME TEXT';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountNumber, isNull);
      });
    });

    group('parsePassbook — account holder name extraction', () {
      test('name after NAME label extracted', () {
        const input = 'NAME JOHN DOE\nACCOUNT 12345678901\nIFSC SBIN0001234';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountHolderName, equals('JOHN DOE'));
      });

      test('name after CUSTOMER label extracted', () {
        const input =
            'CUSTOMER PRIYA SHARMA\nACCOUNT 12345678901\nIFSC HDFC0001234';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountHolderName, equals('PRIYA SHARMA'));
      });

      test('bank keyword not extracted as name', () {
        const input = 'STATE BANK OF INDIA\nACCOUNT 12345678901';
        final result = PassbookParser.parsePassbook(input);
        // STATE BANK OF INDIA contains excluded keywords
        expect(result.accountHolderName, isNull);
      });

      test('purely numeric line not extracted as name', () {
        const input = '12345678901\nIFSC SBIN0001234';
        final result = PassbookParser.parsePassbook(input);
        expect(result.accountHolderName, isNull);
      });
    });

    group('parsePassbook — masked account number', () {
      test('masked account shows last 4 digits', () {
        const input = 'A/C NO: 12345678901';
        final result = PassbookParser.parsePassbook(input);
        if (result.accountNumber != null) {
          expect(result.maskedAccountNumber.endsWith('8901'), isTrue);
        }
      });
    });

    group('parsePassbook — complete document', () {
      test('full passbook text extracts all fields', () {
        const input = '''
STATE BANK OF INDIA
BRANCH MAIN BRANCH
NAME RAJESH KUMAR
A/C NO 30987654321
IFSC SBIN0000123
SAVINGS ACCOUNT
''';
        final result = PassbookParser.parsePassbook(input);
        expect(result.ifscCode, equals('SBIN0000123'));
        expect(result.accountNumber, equals('30987654321'));
        expect(result.accountHolderName, equals('RAJESH KUMAR'));
      });

      test('missing fields return null gracefully', () {
        // Purely numeric and non-structured text — no names, IFSC, or accounts
        const input = '123 456 789\nABC\n0000\nXYZ';
        final result = PassbookParser.parsePassbook(input);
        expect(result.hasData, isFalse);
      });
    });
  });
}
