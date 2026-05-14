import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/services/ocr_service.dart';
import '../../data/passbook_parser.dart';
import 'passbook_scanner_event.dart';
import 'passbook_scanner_state.dart';

class PassbookScannerBloc
    extends Bloc<PassbookScannerEvent, PassbookScannerState> {
  final OcrService _ocrService;
  final ImagePicker _imagePicker;
  CameraController? _cameraController;

  PassbookScannerBloc({OcrService? ocrService, ImagePicker? imagePicker})
      : _ocrService = ocrService ?? OcrService(),
        _imagePicker = imagePicker ?? ImagePicker(),
        super(const PassbookScannerInitial()) {
    on<PassbookScannerInitializeCamera>(_onInitializeCamera);
    on<PassbookScannerProcessImage>(_onProcessImage);
    on<PassbookScannerPickFromGallery>(_onPickFromGallery);
    on<PassbookScannerReset>(_onReset);
    on<PassbookScannerDisposeCamera>(_onDisposeCamera);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Camera Initialization
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onInitializeCamera(
    PassbookScannerInitializeCamera event,
    Emitter<PassbookScannerState> emit,
  ) async {
    try {
      final status = await Permission.camera.status;

      if (status.isPermanentlyDenied) {
        emit(const PassbookScannerPermissionDenied(isPermanent: true));
        return;
      }

      if (!status.isGranted) {
        final result = await Permission.camera.request();
        if (result.isPermanentlyDenied) {
          emit(const PassbookScannerPermissionDenied(isPermanent: true));
          return;
        }
        if (!result.isGranted) {
          emit(const PassbookScannerPermissionDenied(isPermanent: false));
          return;
        }
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        emit(const PassbookScannerFailure('No camera found on this device.'));
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.veryHigh, // was: high — more pixels = better OCR
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _cameraController!.initialize();

      // Lock autofocus and auto-exposure so text is always sharp
      await _cameraController!.setFocusMode(FocusMode.auto);
      await _cameraController!.setExposureMode(ExposureMode.auto);

      emit(PassbookScannerCameraReady(_cameraController!));
    } catch (e) {
      emit(PassbookScannerFailure(
          'Failed to initialize camera: ${e.toString()}'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Process Captured Image
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onProcessImage(
    PassbookScannerProcessImage event,
    Emitter<PassbookScannerState> emit,
  ) async {
    emit(PassbookScannerLoading(controller: _cameraController));

    try {
      final rawText = await _ocrService.extractText(event.imagePath);

      // ML Kit has read the file — safe to delete the temp capture now
      File(event.imagePath).delete().catchError((_) {});

      final bankDetails = PassbookParser.parsePassbook(rawText);

      // Emit success when any banking field was detected,
      // missing fields are shown as N/A in the result page
      if (!bankDetails.hasData) {
        emit(const PassbookScannerFailure(
          'No banking details detected. Ensure the passbook is flat and well-lit.',
        ));
        return;
      }

      emit(PassbookScannerSuccess(bankDetails));
    } on OcrException catch (e) {
      emit(PassbookScannerFailure(e.message));
    } catch (e) {
      emit(PassbookScannerFailure(
          'An unexpected error occurred: ${e.toString()}'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Gallery Picker
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onPickFromGallery(
    PassbookScannerPickFromGallery event,
    Emitter<PassbookScannerState> emit,
  ) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null) return; // User cancelled

      emit(const PassbookScannerLoading());

      final rawText = await _ocrService.extractText(picked.path);
      final bankDetails = PassbookParser.parsePassbook(rawText);

      // Gallery images are managed by the OS — no deletion needed

      if (!bankDetails.hasData) {
        emit(const PassbookScannerFailure(
          'No banking details detected in the selected image.',
        ));
        return;
      }

      emit(PassbookScannerSuccess(bankDetails));
    } on OcrException catch (e) {
      emit(PassbookScannerFailure(e.message));
    } catch (e) {
      emit(PassbookScannerFailure('Gallery error: ${e.toString()}'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Reset & Dispose
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onReset(
    PassbookScannerReset event,
    Emitter<PassbookScannerState> emit,
  ) async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      emit(PassbookScannerCameraReady(_cameraController!));
    } else {
      add(const PassbookScannerInitializeCamera());
    }
  }

  Future<void> _onDisposeCamera(
    PassbookScannerDisposeCamera event,
    Emitter<PassbookScannerState> emit,
  ) async {
    await _cameraController?.dispose();
    _cameraController = null;
  }

  @override
  Future<void> close() async {
    await _cameraController?.dispose();
    await _ocrService.dispose();
    return super.close();
  }
}
