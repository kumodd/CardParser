import 'package:equatable/equatable.dart';

abstract class CardScannerEvent extends Equatable {
  const CardScannerEvent();

  @override
  List<Object?> get props => [];
}

/// Initialize the camera controller.
class CardScannerInitializeCamera extends CardScannerEvent {
  const CardScannerInitializeCamera();
}

/// Process image at [imagePath] through OCR and parser.
class CardScannerProcessImage extends CardScannerEvent {
  final String imagePath;
  const CardScannerProcessImage(this.imagePath);

  @override
  List<Object?> get props => [imagePath];
}

/// User wants to pick an image from the gallery.
class CardScannerPickFromGallery extends CardScannerEvent {
  const CardScannerPickFromGallery();
}

/// User requested to reset and scan again.
class CardScannerReset extends CardScannerEvent {
  const CardScannerReset();
}

/// Camera was disposed (e.g. page popped).
class CardScannerDisposeCamera extends CardScannerEvent {
  const CardScannerDisposeCamera();
}
