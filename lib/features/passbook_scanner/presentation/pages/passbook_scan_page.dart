import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/error_screen.dart';
import '../../../../shared/widgets/loading_overlay.dart';
import '../../../../shared/widgets/scan_overlay.dart';
import '../bloc/passbook_scanner_bloc.dart';
import '../bloc/passbook_scanner_event.dart';
import '../bloc/passbook_scanner_state.dart';
import 'passbook_result_page.dart';

class PassbookScanPage extends StatelessWidget {
  const PassbookScanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          PassbookScannerBloc()..add(const PassbookScannerInitializeCamera()),
      child: const _PassbookScanView(),
    );
  }
}

class _PassbookScanView extends StatefulWidget {
  const _PassbookScanView();

  @override
  State<_PassbookScanView> createState() => _PassbookScanViewState();
}

class _PassbookScanViewState extends State<_PassbookScanView> {
  bool _isFlashOn = false;

  /// Auto-scan timer — fires every 3 s while camera is ready.
  Timer? _autoScanTimer;

  /// Guard against overlapping captures.
  bool _isCapturing = false;

  @override
  void dispose() {
    _stopAutoScan();
    context
        .read<PassbookScannerBloc>()
        .add(const PassbookScannerDisposeCamera());
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Auto-scan helpers
  // ─────────────────────────────────────────────────────────────────────────

  void _startAutoScan(BuildContext context, CameraController controller) {
    // Give the user 1.5 s to position the passbook before first capture
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted || _autoScanTimer != null) return;
      _autoScanTimer = Timer.periodic(
        const Duration(milliseconds: 3000),
        (_) => _onCapture(context, controller, auto: true),
      );
    });
  }

  void _stopAutoScan() {
    _autoScanTimer?.cancel();
    _autoScanTimer = null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Capture
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onCapture(
    BuildContext context,
    CameraController controller, {
    bool auto = false,
  }) async {
    if (_isCapturing) return;
    _isCapturing = true;

    try {
      if (!auto) HapticFeedback.mediumImpact();

      // Point AF/AE at the center of the frame where the passbook text is,
      // then wait for autofocus to settle before capturing.
      try {
        await controller.setFocusPoint(const Offset(0.5, 0.5));
        await controller.setExposurePoint(const Offset(0.5, 0.5));
        await Future.delayed(const Duration(milliseconds: 350));
      } catch (_) {
        // Some devices don't support setFocusPoint — continue anyway
      }

      final XFile file = await controller.takePicture();
      if (context.mounted) {
        context
            .read<PassbookScannerBloc>()
            .add(PassbookScannerProcessImage(file.path));
      }
    } catch (e) {
      if (context.mounted && !auto) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Capture failed: ${e.toString()}')),
        );
      }
    } finally {
      _isCapturing = false;
    }
  }

  void _toggleFlash(BuildContext context, CameraController controller) async {
    setState(() => _isFlashOn = !_isFlashOn);
    await controller.setFlashMode(
      _isFlashOn ? FlashMode.torch : FlashMode.off,
    );
  }

  void _pickFromGallery(BuildContext context) {
    _stopAutoScan();
    context
        .read<PassbookScannerBloc>()
        .add(const PassbookScannerPickFromGallery());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PassbookScannerBloc, PassbookScannerState>(
      listener: (context, state) {
        if (state is PassbookScannerSuccess) {
          _stopAutoScan();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  PassbookResultPage(bankDetails: state.bankDetails),
            ),
          ).then((_) {
            if (context.mounted) {
              context
                  .read<PassbookScannerBloc>()
                  .add(const PassbookScannerReset());
            }
          });
        }

        if (state is PassbookScannerFailure) {
          _stopAutoScan();
        }

        // Resume auto-scan once camera is ready again (after reset)
        if (state is PassbookScannerCameraReady) {
          _startAutoScan(context, state.controller);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, PassbookScannerState state) {
    if (state is PassbookScannerPermissionDenied) {
      return _buildPermissionDenied(context, state.isPermanent);
    }

    if (state is PassbookScannerFailure) {
      return ErrorScreen(
        message: state.message,
        tips: AppStrings.passbookScanTips,
        onRetry: () => context
            .read<PassbookScannerBloc>()
            .add(const PassbookScannerReset()),
        onGoHome: () =>
            Navigator.popUntil(context, (route) => route.isFirst),
      );
    }

    if (state is PassbookScannerCameraReady ||
        state is PassbookScannerLoading) {
      final CameraController? controller;
      if (state is PassbookScannerCameraReady) {
        controller = state.controller;
      } else {
        controller = (state as PassbookScannerLoading).controller;
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview
          if (controller != null && controller.value.isInitialized)
            CameraPreview(controller),

          // Scan overlay — taller frame for passbook (full page height)
          ScanOverlay(
            hintText: AppStrings.alignPassbook,
            frameHeightFraction: 0.40,
          ),

          // Top bar
          _buildTopBar(context, controller),

          // Bottom controls
          if (controller != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildBottomControls(context, controller),
            ),

          // Auto-scan indicator badge
          if (state is PassbookScannerCameraReady)
            Positioned(
              top: kToolbarHeight + 16,
              right: 16,
              child: _AutoScanBadge(),
            ),

          // Loading overlay during OCR
          if (state is PassbookScannerLoading) const LoadingOverlay(),
        ],
      );
    }

    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    );
  }

  Widget _buildTopBar(BuildContext context, CameraController? controller) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                key: const Key('passbook_scan_back_button'),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const Text(
                AppStrings.scanPassbook,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
              if (controller != null)
                IconButton(
                  key: const Key('passbook_flash_toggle'),
                  icon: Icon(
                    _isFlashOn ? Icons.flash_on : Icons.flash_off,
                    color: _isFlashOn ? AppColors.primary : Colors.white,
                  ),
                  onPressed: () => _toggleFlash(context, controller),
                )
              else
                const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls(
      BuildContext context, CameraController controller) {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.8)],
        ),
      ),
      child: Column(
        children: [
          Text(
            'Scanning automatically • Tap to scan now',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Gallery button
              GestureDetector(
                key: const Key('passbook_gallery_button'),
                onTap: () => _pickFromGallery(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.photo_library_outlined,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      AppStrings.gallery,
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),

              // Capture button (blue accent for passbook vs gold for card)
              GestureDetector(
                key: const Key('passbook_capture_button'),
                onTap: () => _onCapture(context, controller),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1C6EF7), Color(0xFF5BA4FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1C6EF7).withValues(alpha: 0.4),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),

              // Placeholder for symmetry
              const SizedBox(width: 52),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionDenied(BuildContext context, bool isPermanent) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.bgGradient),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.camera_alt_outlined,
                    color: AppColors.textSecondary, size: 60),
                const SizedBox(height: 20),
                Text(
                  isPermanent
                      ? AppStrings.errorPermissionPermanent
                      : AppStrings.errorPermissionDenied,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                if (isPermanent)
                  ElevatedButton.icon(
                    key: const Key('passbook_open_settings_button'),
                    onPressed: openAppSettings,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text(AppStrings.openSettings),
                  )
                else
                  ElevatedButton.icon(
                    key: const Key('passbook_retry_permission_button'),
                    onPressed: () => context
                        .read<PassbookScannerBloc>()
                        .add(const PassbookScannerInitializeCamera()),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Grant Permission'),
                  ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    AppStrings.goHome,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Pulsing AUTO badge (same design as card scanner)
// ─────────────────────────────────────────────────────────────────────────

class _AutoScanBadge extends StatefulWidget {
  @override
  State<_AutoScanBadge> createState() => _AutoScanBadgeState();
}

class _AutoScanBadgeState extends State<_AutoScanBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          // Blue accent for passbook (vs gold for card)
          color: const Color(0xFF1C6EF7).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.radar_rounded, color: Colors.white, size: 12),
            SizedBox(width: 4),
            Text(
              'AUTO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
