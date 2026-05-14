import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import '../../domain/models/card_details.dart';

abstract class CardScannerState extends Equatable {
  const CardScannerState();

  @override
  List<Object?> get props => [];
}

/// Initial state — camera not yet initialized.
class CardScannerInitial extends CardScannerState {
  const CardScannerInitial();
}

/// Camera is ready and showing preview.
class CardScannerCameraReady extends CardScannerState {
  final CameraController controller;
  const CardScannerCameraReady(this.controller);

  @override
  List<Object?> get props => [controller];
}

/// OCR and parsing in progress — carries the controller so preview stays visible.
class CardScannerLoading extends CardScannerState {
  final CameraController? controller;
  const CardScannerLoading({this.controller});

  @override
  List<Object?> get props => [controller];
}

/// Parsing succeeded.
class CardScannerSuccess extends CardScannerState {
  final CardDetails cardDetails;
  const CardScannerSuccess(this.cardDetails);

  @override
  List<Object?> get props => [cardDetails];
}

/// Parsing or camera failed with [message].
class CardScannerFailure extends CardScannerState {
  final String message;
  const CardScannerFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Camera permission denied.
class CardScannerPermissionDenied extends CardScannerState {
  final bool isPermanent;
  const CardScannerPermissionDenied({this.isPermanent = false});

  @override
  List<Object?> get props => [isPermanent];
}
