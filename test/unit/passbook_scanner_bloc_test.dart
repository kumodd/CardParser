import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:image_picker/image_picker.dart';

import 'package:card_parser/core/services/ocr_service.dart';
import 'package:card_parser/features/passbook_scanner/presentation/bloc/passbook_scanner_bloc.dart';
import 'package:card_parser/features/passbook_scanner/presentation/bloc/passbook_scanner_event.dart';
import 'package:card_parser/features/passbook_scanner/presentation/bloc/passbook_scanner_state.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Mocks
// ─────────────────────────────────────────────────────────────────────────────

class MockOcrService extends Mock implements OcrService {}
class MockImagePicker extends Mock implements ImagePicker {}

// ─────────────────────────────────────────────────────────────────────────────
// Tests
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  late MockOcrService mockOcr;
  late MockImagePicker mockPicker;

  setUpAll(() {
    registerFallbackValue('');
    registerFallbackValue(ImageSource.gallery);
  });

  setUp(() {
    mockOcr = MockOcrService();
    mockPicker = MockImagePicker();
    when(() => mockOcr.dispose()).thenAnswer((_) async {});
  });

  const fakeImagePath = '/tmp/fake_passbook.jpg';

  const validPassbookOcr = '''
STATE BANK OF INDIA
NAME RAJESH KUMAR
A/C NO 30987654321
IFSC SBIN0000123
SAVINGS ACCOUNT
''';

  group('PassbookScannerBloc — processImage', () {
    test('initial state is PassbookScannerInitial', () {
      final bloc = PassbookScannerBloc(
          ocrService: mockOcr, imagePicker: mockPicker);
      expect(bloc.state, isA<PassbookScannerInitial>());
      bloc.close();
    });

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Success] when OCR returns valid passbook text',
      build: () {
        when(() => mockOcr.extractText(any()))
            .thenAnswer((_) async => validPassbookOcr);
        return PassbookScannerBloc(
            ocrService: mockOcr, imagePicker: mockPicker);
      },
      act: (bloc) => bloc.add(const PassbookScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerSuccess>(),
      ],
      verify: (bloc) {
        final lastState = bloc.state;
        expect(lastState, isA<PassbookScannerSuccess>());
        if (lastState is PassbookScannerSuccess) {
          expect(lastState.bankDetails.ifscCode, equals('SBIN0000123'));
          expect(lastState.bankDetails.accountNumber, equals('30987654321'));
          expect(lastState.bankDetails.accountHolderName, equals('RAJESH KUMAR'));
        }
      },
    );

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Failure] when OCR throws OcrException',
      build: () {
        when(() => mockOcr.extractText(any()))
            .thenThrow(const OcrException('No text found in the image.'));
        return PassbookScannerBloc(
            ocrService: mockOcr, imagePicker: mockPicker);
      },
      act: (bloc) => bloc.add(const PassbookScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerFailure>(),
      ],
      verify: (bloc) {
        final lastState = bloc.state;
        expect(lastState, isA<PassbookScannerFailure>());
        if (lastState is PassbookScannerFailure) {
          expect(lastState.message, contains('No text'));
        }
      },
    );

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Failure] when no banking data is detected',
      build: () {
        // Purely numeric garbage — no names, no IFSC, no account numbers
        when(() => mockOcr.extractText(any()))
            .thenAnswer((_) async => '123 456\n789 000\n0000');
        return PassbookScannerBloc(
            ocrService: mockOcr, imagePicker: mockPicker);
      },
      act: (bloc) => bloc.add(const PassbookScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerFailure>(),
      ],
    );
  });

  group('PassbookScannerBloc — gallery pick', () {
    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits [Loading, Success] when gallery image has valid passbook text',
      build: () {
        when(() => mockPicker.pickImage(
              source: any(named: 'source'),
              imageQuality: any(named: 'imageQuality'),
            )).thenAnswer((_) async => XFile(fakeImagePath));
        when(() => mockOcr.extractText(any()))
            .thenAnswer((_) async => validPassbookOcr);
        return PassbookScannerBloc(
            ocrService: mockOcr, imagePicker: mockPicker);
      },
      act: (bloc) => bloc.add(const PassbookScannerPickFromGallery()),
      expect: () => [
        isA<PassbookScannerLoading>(),
        isA<PassbookScannerSuccess>(),
      ],
    );

    blocTest<PassbookScannerBloc, PassbookScannerState>(
      'emits nothing when gallery picker is cancelled (returns null)',
      build: () {
        when(() => mockPicker.pickImage(
              source: any(named: 'source'),
              imageQuality: any(named: 'imageQuality'),
            )).thenAnswer((_) async => null);
        return PassbookScannerBloc(
            ocrService: mockOcr, imagePicker: mockPicker);
      },
      act: (bloc) => bloc.add(const PassbookScannerPickFromGallery()),
      expect: () => <PassbookScannerState>[], // No state emissions on cancel
    );
  });
}
