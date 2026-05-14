import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/services/ocr_service.dart';
import '../../data/card_parser.dart';
import 'card_scanner_event.dart';
import 'card_scanner_state.dart';

class CardScannerBloc extends Bloc<CardScannerEvent, CardScannerState> {
  final OcrService _ocrService;
  final ImagePicker _imagePicker;
  CameraController? _cameraController;

  CardScannerBloc({OcrService? ocrService, ImagePicker? imagePicker})
      : _ocrService = ocrService ?? OcrService(),
        _imagePicker = imagePicker ?? ImagePicker(),
        super(const CardScannerInitial()) {
    on<CardScannerInitializeCamera>(_onInitializeCamera);
    on<CardScannerProcessImage>(_onProcessImage);
    on<CardScannerPickFromGallery>(_onPickFromGallery);
    on<CardScannerReset>(_onReset);
    on<CardScannerDisposeCamera>(_onDisposeCamera);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Camera Initialization with Permission Handling
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onInitializeCamera(
    CardScannerInitializeCamera event,
    Emitter<CardScannerState> emit,
  ) async {
    try {
      // Check camera permission
      final status = await Permission.camera.status;

      if (status.isPermanentlyDenied) {
        emit(const CardScannerPermissionDenied(isPermanent: true));
        return;
      }

      if (!status.isGranted) {
        final result = await Permission.camera.request();
        if (result.isPermanentlyDenied) {
          emit(const CardScannerPermissionDenied(isPermanent: true));
          return;
        }
        if (!result.isGranted) {
          emit(const CardScannerPermissionDenied(isPermanent: false));
          return;
        }
      }

      // Get available cameras
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        emit(const CardScannerFailure('No camera found on this device.'));
        return;
      }

      // Initialize the back camera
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

      // Lock autofocus and auto-exposure so the card is always sharp
      await _cameraController!.setFocusMode(FocusMode.auto);
      await _cameraController!.setExposureMode(ExposureMode.auto);

      emit(CardScannerCameraReady(_cameraController!));
    } catch (e) {
      emit(CardScannerFailure('Failed to initialize camera: ${e.toString()}'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Image Processing — OCR → Parse → Emit
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onProcessImage(
    CardScannerProcessImage event,
    Emitter<CardScannerState> emit,
  ) async {
    emit(CardScannerLoading(controller: _cameraController));

    try {
      final rawText = await _ocrService.extractText(event.imagePath);

      // ML Kit has read the file — safe to delete the temp capture now
      File(event.imagePath).delete().catchError((_) {});

      final cardDetails = CardParser.parseCard(rawText);

      // Emit success if at least the card number was detected,
      // even if expiry/name are missing (shown as N/A in UI)
      if (cardDetails.cardNumber == null && !cardDetails.hasData) {
        emit(const CardScannerFailure(
          'No card number detected. Ensure the card is well-lit and flat.',
        ));
        return;
      }

      emit(CardScannerSuccess(cardDetails));
    } on OcrException catch (e) {
      emit(CardScannerFailure(e.message));
    } catch (e) {
      emit(CardScannerFailure('An unexpected error occurred: ${e.toString()}'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Gallery Picker
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onPickFromGallery(
    CardScannerPickFromGallery event,
    Emitter<CardScannerState> emit,
  ) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null) return; // User cancelled

      emit(const CardScannerLoading());

      final rawText = await _ocrService.extractText(picked.path);
      final cardDetails = CardParser.parseCard(rawText);

      // Gallery images are managed by the OS — no deletion needed

      if (!cardDetails.hasData) {
        emit(const CardScannerFailure(
          'No valid card details detected in the selected image.',
        ));
        return;
      }

      emit(CardScannerSuccess(cardDetails));
    } on OcrException catch (e) {
      emit(CardScannerFailure(e.message));
    } catch (e) {
      emit(CardScannerFailure('Gallery error: ${e.toString()}'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Reset
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onReset(
    CardScannerReset event,
    Emitter<CardScannerState> emit,
  ) async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      emit(CardScannerCameraReady(_cameraController!));
    } else {
      add(const CardScannerInitializeCamera());
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Dispose
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onDisposeCamera(
    CardScannerDisposeCamera event,
    Emitter<CardScannerState> emit,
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
