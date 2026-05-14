import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Wrapper around Google ML Kit Text Recognition.
/// Handles initialization, text extraction, and cleanup.
class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  /// Extracts text from the image at [imagePath], preserving the spatial
  /// line structure that ML Kit detected.
  ///
  /// Instead of using [RecognizedText.text] (which collapses everything into
  /// a flat blob separated by spaces), we walk:
  ///   block → line → element
  /// and reconstruct text with real newlines between lines and blank lines
  /// between blocks. This ensures the card number, expiry, and holder name
  /// each occupy their own line, matching what the parser expects.
  ///
  /// Throws [OcrException] if recognition fails or returns empty text.
  Future<String> extractText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);

    try {
      final RecognizedText recognizedText =
          await _recognizer.processImage(inputImage);

      // Build structured output: preserve block/line boundaries
      final buffer = StringBuffer();

      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          // Join elements on the same physical line with a space
          final lineText =
              line.elements.map((e) => e.text).join(' ').trim();
          if (lineText.isNotEmpty) {
            buffer.writeln(lineText);
          }
        }
        // Blank line between blocks — helps parser distinguish
        // card number block from name block from expiry block
        buffer.writeln();
      }

      final structured = buffer.toString().trim();

      if (structured.isEmpty) {
        throw OcrException('No text found in the image.');
      }

      return structured;
    } catch (e) {
      if (e is OcrException) rethrow;
      throw OcrException('OCR processing failed: ${e.toString()}');
    }
  }

  /// Releases ML Kit resources. Call when the scanner is disposed.
  Future<void> dispose() async {
    await _recognizer.close();
  }
}

/// Custom exception for OCR failures.
class OcrException implements Exception {
  final String message;
  const OcrException(this.message);

  @override
  String toString() => 'OcrException: $message';
}
