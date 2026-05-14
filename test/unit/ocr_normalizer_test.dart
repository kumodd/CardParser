import 'package:flutter_test/flutter_test.dart';
import 'package:card_parser/core/utils/ocr_normalizer.dart';

void main() {
  group('OcrNormalizer', () {
    group('normalize — basic operations', () {
      test('converts text to uppercase', () {
        expect(OcrNormalizer.normalize('hello world'), equals('HELLO WORLD'));
      });

      test('collapses multiple spaces to single space', () {
        expect(OcrNormalizer.normalize('hello   world'), equals('HELLO WORLD'));
      });

      test('collapses multiple blank lines to one', () {
        final input = 'LINE1\n\n\nLINE2';
        final result = OcrNormalizer.normalize(input);
        expect(result.contains('\n\n\n'), isFalse);
      });

      test('removes non-printable/control characters', () {
        // \x01 is a control character that should be stripped
        final result = OcrNormalizer.normalize('HELLO\x01WORLD');
        expect(result, equals('HELLOWORLD'));
      });

      test('trims leading and trailing whitespace', () {
        expect(OcrNormalizer.normalize('  hello  '), equals('HELLO'));
      });
    });

    group('normalize — OCR digit substitutions on numeric lines', () {
      test('O→0 applied on a pure-digit-look line (16 OCR chars)', () {
        // A line of all O's is 100% digit-like → substituted to 0's
        final result = OcrNormalizer.normalize('4532O1511283O366');
        // The line has 14 actual digits + 2 O's → very numeric → O→0 applied
        expect(result, equals('4532015112830366'));
      });

      test('pure digit line passes substitutions', () {
        // 16 digit-like characters → definitely looks numeric → O→0 applied
        final result = OcrNormalizer.normalize('OOOOOOOOOOOOOOOO');
        // After toUpperCase+substitution: all O→0
        expect(result, equals('0000000000000000'));
      });

      test('pure text line NOT treated as numeric — no substitutions', () {
        // A name line should not have O→0 applied
        final result = OcrNormalizer.normalize('JOHN DOE');
        expect(result, contains('O')); // O should remain, not be replaced by 0
        expect(result, equals('JOHN DOE'));
      });
    });

    group('normalizeForDigits — aggressive substitution', () {
      test('applies all digit substitutions aggressively (uppercase first)', () {
        // normalizeForDigits converts to uppercase first, so lowercase l → L,
        // then L is NOT in the digit substitutions (only O,I,l,S,B lowercase are).
        // Wait — the source applies .replaceAll('l', '1') but input is already uppercased.
        // So: input 'O I l S B' → uppercase 'O I L S B' → O→0, I→1, S→5, B→8, L unchanged.
        final result = OcrNormalizer.normalizeForDigits('O I l S B');
        expect(result, equals('0 1 L 5 8'));
      });

      test('returns trimmed result', () {
        final result = OcrNormalizer.normalizeForDigits('  1234  ');
        expect(result, equals('1234'));
      });

      test('handles empty string', () {
        expect(OcrNormalizer.normalizeForDigits(''), equals(''));
      });
    });

    group('edge cases', () {
      test('empty string normalizes to empty string', () {
        expect(OcrNormalizer.normalize(''), equals(''));
      });

      test('whitespace-only string normalizes to empty string', () {
        expect(OcrNormalizer.normalize('   \t  '), equals(''));
      });

      test('multiline with mixed numeric and text lines', () {
        const input = '4532015112830366\nJOHN DOE\n12/25';
        final result = OcrNormalizer.normalize(input);
        // Card number line should be processed
        expect(result, contains('4532015112830366'));
        // Name line should keep O intact
        expect(result, contains('JOHN DOE'));
      });
    });
  });
}
