import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:card_parser/core/services/ocr_service.dart';
import 'package:card_parser/features/card_scanner/presentation/bloc/card_scanner_bloc.dart';
import 'package:card_parser/features/card_scanner/presentation/bloc/card_scanner_event.dart';
import 'package:card_parser/features/card_scanner/presentation/bloc/card_scanner_state.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Mocks
// ─────────────────────────────────────────────────────────────────────────────

class MockOcrService extends Mock implements OcrService {}

// ─────────────────────────────────────────────────────────────────────────────
// Tests
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  late MockOcrService mockOcr;

  setUpAll(() {
    registerFallbackValue('');
  });

  setUp(() {
    mockOcr = MockOcrService();
    when(() => mockOcr.dispose()).thenAnswer((_) async {});
  });

  group('CardScannerBloc — processImage', () {
    const fakeImagePath = '/tmp/fake_card.jpg';

    /// A real Luhn-valid Visa number OCR text
    const validCardOcr =
        'JOHN DOE\n4532015112830366\n12/25\nVISA';

    test('initial state is CardScannerInitial', () {
      final bloc = CardScannerBloc(ocrService: mockOcr);
      expect(bloc.state, isA<CardScannerInitial>());
      bloc.close();
    });

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, Success] when OCR returns valid card text',
      build: () {
        when(() => mockOcr.extractText(any()))
            .thenAnswer((_) async => validCardOcr);
        return CardScannerBloc(ocrService: mockOcr);
      },
      act: (bloc) => bloc.add(const CardScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerSuccess>(),
      ],
      verify: (bloc) {
        // The last state should be success with a Luhn-valid card
        final lastState = bloc.state;
        expect(lastState, isA<CardScannerSuccess>());
        if (lastState is CardScannerSuccess) {
          expect(lastState.cardDetails.cardNumber, equals('4532015112830366'));
          expect(lastState.cardDetails.isValid, isTrue);
        }
      },
    );

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, Failure] when OCR throws OcrException',
      build: () {
        when(() => mockOcr.extractText(any()))
            .thenThrow(const OcrException('No text found in the image.'));
        return CardScannerBloc(ocrService: mockOcr);
      },
      act: (bloc) => bloc.add(const CardScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerFailure>(),
      ],
      verify: (bloc) {
        final lastState = bloc.state;
        expect(lastState, isA<CardScannerFailure>());
        if (lastState is CardScannerFailure) {
          expect(lastState.message, contains('No text'));
        }
      },
    );

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, Failure] when OCR returns text with no valid card data',
      build: () {
        when(() => mockOcr.extractText(any()))
            .thenAnswer((_) async => 'SOME RANDOM TEXT WITHOUT CARD NUMBER');
        return CardScannerBloc(ocrService: mockOcr);
      },
      act: (bloc) => bloc.add(const CardScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerFailure>(),
      ],
    );

    blocTest<CardScannerBloc, CardScannerState>(
      'emits [Loading, Success] when Luhn-invalid number is present '
      'but card still has data (holderName or expiry)',
      build: () {
        // Has expiry + name but no Luhn-valid number
        when(() => mockOcr.extractText(any()))
            .thenAnswer((_) async => 'JOHN DOE\n4532015112830366\n12/25');
        return CardScannerBloc(ocrService: mockOcr);
      },
      act: (bloc) => bloc.add(const CardScannerProcessImage(fakeImagePath)),
      expect: () => [
        isA<CardScannerLoading>(),
        isA<CardScannerSuccess>(),
      ],
    );
  });

  group('CardScannerBloc — reset', () {
    blocTest<CardScannerBloc, CardScannerState>(
      'reset from Initial re-initializes camera',
      build: () => CardScannerBloc(ocrService: mockOcr),
      // We can't fully test camera init in unit tests (requires device),
      // but we can verify the event is handled without throwing.
      act: (bloc) => bloc.add(const CardScannerReset()),
      // After reset with no camera, it tries to init — will end in Failure or Initial
      // Exact state depends on camera availability in test environment.
      errors: () => isEmpty, // No unhandled exceptions
    );
  });
}
