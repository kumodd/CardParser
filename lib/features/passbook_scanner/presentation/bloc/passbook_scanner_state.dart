import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import '../../domain/models/bank_details.dart';

abstract class PassbookScannerState extends Equatable {
  const PassbookScannerState();

  @override
  List<Object?> get props => [];
}

/// Initial state.
class PassbookScannerInitial extends PassbookScannerState {
  const PassbookScannerInitial();
}

/// Camera ready and showing preview.
class PassbookScannerCameraReady extends PassbookScannerState {
  final CameraController controller;
  const PassbookScannerCameraReady(this.controller);

  @override
  List<Object?> get props => [controller];
}

/// OCR and parsing in progress — carries the controller so preview stays visible.
class PassbookScannerLoading extends PassbookScannerState {
  final CameraController? controller;
  const PassbookScannerLoading({this.controller});

  @override
  List<Object?> get props => [controller];
}

/// Parsing succeeded.
class PassbookScannerSuccess extends PassbookScannerState {
  final BankDetails bankDetails;
  const PassbookScannerSuccess(this.bankDetails);

  @override
  List<Object?> get props => [bankDetails];
}

/// Parsing or camera failed.
class PassbookScannerFailure extends PassbookScannerState {
  final String message;
  const PassbookScannerFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Camera permission denied.
class PassbookScannerPermissionDenied extends PassbookScannerState {
  final bool isPermanent;
  const PassbookScannerPermissionDenied({this.isPermanent = false});

  @override
  List<Object?> get props => [isPermanent];
}
