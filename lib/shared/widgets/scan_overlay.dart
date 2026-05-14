import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Camera scan overlay — draws a rectangular guide frame over the camera
/// preview with corner brackets, an animated scanning line, and a hint label.
class ScanOverlay extends StatefulWidget {
  final String hintText;
  final double frameWidthFraction;
  final double frameHeightFraction;

  const ScanOverlay({
    super.key,
    required this.hintText,
    this.frameWidthFraction = 0.85,
    this.frameHeightFraction = 0.30,
  });

  @override
  State<ScanOverlay> createState() => _ScanOverlayState();
}

class _ScanOverlayState extends State<ScanOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lineController;
  late final Animation<double> _lineAnim;

  @override
  void initState() {
    super.initState();
    _lineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _lineAnim = CurvedAnimation(
      parent: _lineController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _lineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final frameW = constraints.maxWidth * widget.frameWidthFraction;
        final frameH = constraints.maxHeight * widget.frameHeightFraction;
        final frameX = (constraints.maxWidth - frameW) / 2;
        final frameY = (constraints.maxHeight - frameH) / 2;

        return Stack(
          children: [
            // Dark overlay with hole
            CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _OverlayPainter(
                frameRect: Rect.fromLTWH(frameX, frameY, frameW, frameH),
              ),
            ),

            // Corner brackets
            Positioned(
              left: frameX,
              top: frameY,
              child: _CornerBrackets(width: frameW, height: frameH),
            ),

            // Animated scanning line inside the frame
            Positioned(
              left: frameX + 2,
              top: frameY,
              width: frameW - 4,
              height: frameH,
              child: AnimatedBuilder(
                animation: _lineAnim,
                builder: (_, __) {
                  final lineY = frameH * _lineAnim.value;
                  return CustomPaint(
                    painter: _ScanLinePainter(
                      yOffset: lineY,
                      frameHeight: frameH,
                    ),
                  );
                },
              ),
            ),

            // Hint text below frame
            Positioned(
              left: 0,
              right: 0,
              top: frameY + frameH + 20,
              child: Text(
                widget.hintText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  shadows: [
                    Shadow(color: Colors.black, blurRadius: 4),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Paints a dark semi-transparent overlay with a transparent rectangular hole.
class _OverlayPainter extends CustomPainter {
  final Rect frameRect;

  const _OverlayPainter({required this.frameRect});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.scanOverlay;

    final fullRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final path = Path()
      ..addRect(fullRect)
      ..addRRect(RRect.fromRectAndRadius(frameRect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) =>
      oldDelegate.frameRect != frameRect;
}

/// Animated horizontal scan line that sweeps up and down inside the frame.
class _ScanLinePainter extends CustomPainter {
  final double yOffset;
  final double frameHeight;

  const _ScanLinePainter({required this.yOffset, required this.frameHeight});

  @override
  void paint(Canvas canvas, Size size) {
    // Gradient line — fades at the edges
    final gradient = LinearGradient(
      colors: [
        AppColors.scanFrame.withValues(alpha: 0.0),
        AppColors.scanFrame.withValues(alpha: 0.9),
        AppColors.scanFrame.withValues(alpha: 0.9),
        AppColors.scanFrame.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.25, 0.75, 1.0],
    );

    final paint = Paint()
      ..shader = gradient.createShader(
        Rect.fromLTWH(0, yOffset, size.width, 2),
      )
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(0, yOffset), Offset(size.width, yOffset), paint);

    // Subtle glow beneath the line
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.scanFrame.withValues(alpha: 0.15),
          AppColors.scanFrame.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, yOffset, size.width, 12))
      ..style = PaintingStyle.fill;

    canvas.drawRect(
      Rect.fromLTWH(0, yOffset, size.width, 12),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanLinePainter oldDelegate) =>
      oldDelegate.yOffset != yOffset;
}

/// Four corner bracket decorations.
class _CornerBrackets extends StatelessWidget {
  final double width;
  final double height;
  static const double _size = 24;
  static const double _thickness = 3;

  const _CornerBrackets({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          // Top-left
          Positioned(
            top: 0,
            left: 0,
            child: _Bracket(corner: _Corner.topLeft),
          ),
          // Top-right
          Positioned(
            top: 0,
            right: 0,
            child: _Bracket(corner: _Corner.topRight),
          ),
          // Bottom-left
          Positioned(
            bottom: 0,
            left: 0,
            child: _Bracket(corner: _Corner.bottomLeft),
          ),
          // Bottom-right
          Positioned(
            bottom: 0,
            right: 0,
            child: _Bracket(corner: _Corner.bottomRight),
          ),
        ],
      ),
    );
  }
}

enum _Corner { topLeft, topRight, bottomLeft, bottomRight }

class _Bracket extends StatelessWidget {
  final _Corner corner;
  static const double _size = 24;
  static const double _thickness = 3;

  const _Bracket({required this.corner});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: CustomPaint(
        painter: _BracketPainter(corner: corner),
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  final _Corner corner;

  const _BracketPainter({required this.corner});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.scanFrame
      ..strokeWidth = _Bracket._thickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    switch (corner) {
      case _Corner.topLeft:
        canvas.drawLine(Offset(0, h), Offset(0, 0), paint);
        canvas.drawLine(Offset(0, 0), Offset(w, 0), paint);
        break;
      case _Corner.topRight:
        canvas.drawLine(Offset(0, 0), Offset(w, 0), paint);
        canvas.drawLine(Offset(w, 0), Offset(w, h), paint);
        break;
      case _Corner.bottomLeft:
        canvas.drawLine(Offset(0, 0), Offset(0, h), paint);
        canvas.drawLine(Offset(0, h), Offset(w, h), paint);
        break;
      case _Corner.bottomRight:
        canvas.drawLine(Offset(w, 0), Offset(w, h), paint);
        canvas.drawLine(Offset(0, h), Offset(w, h), paint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
