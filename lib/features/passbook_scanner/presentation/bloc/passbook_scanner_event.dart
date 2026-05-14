import 'package:equatable/equatable.dart';

abstract class PassbookScannerEvent extends Equatable {
  const PassbookScannerEvent();

  @override
  List<Object?> get props => [];
}

/// Initialize the camera controller.
class PassbookScannerInitializeCamera extends PassbookScannerEvent {
  const PassbookScannerInitializeCamera();
}

/// Process image at [imagePath] through OCR and parser.
class PassbookScannerProcessImage extends PassbookScannerEvent {
  final String imagePath;
  const PassbookScannerProcessImage(this.imagePath);

  @override
  List<Object?> get props => [imagePath];
}

/// User picked an image from gallery.
class PassbookScannerPickFromGallery extends PassbookScannerEvent {
  const PassbookScannerPickFromGallery();
}

/// User requested to reset and scan again.
class PassbookScannerReset extends PassbookScannerEvent {
  const PassbookScannerReset();
}

/// Camera was disposed.
class PassbookScannerDisposeCamera extends PassbookScannerEvent {
  const PassbookScannerDisposeCamera();
}
