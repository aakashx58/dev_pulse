import 'package:flutter/widgets.dart';

/// Vector terminal-bug icon rendered inside the floating debug bubble.
class TerminalBugIcon extends StatelessWidget {
  const TerminalBugIcon({super.key, required this.color, this.size = 38.0});

  /// Stroke color of the icon.
  final Color color;

  /// Square dimensions of the icon.
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      key: const Key('dev_pulse_icon'),
      size: Size.square(size),
      painter: _TerminalBugPainter(color: color),
    );
  }
}

class _TerminalBugPainter extends CustomPainter {
  const _TerminalBugPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final promptPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.082
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Plump squircle-style bug body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.19, h * 0.28, w * 0.81, h * 0.83),
      Radius.circular(w * 0.23),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // Top antennae
    canvas.drawLine(
      Offset(w * 0.35, h * 0.29),
      Offset(w * 0.24, h * 0.11),
      bodyPaint,
    );
    canvas.drawLine(
      Offset(w * 0.65, h * 0.29),
      Offset(w * 0.76, h * 0.11),
      bodyPaint,
    );

    // Upper-middle horizontal legs
    canvas.drawLine(
      Offset(w * 0.18, h * 0.48),
      Offset(w * 0.08, h * 0.48),
      bodyPaint,
    );
    canvas.drawLine(
      Offset(w * 0.82, h * 0.48),
      Offset(w * 0.92, h * 0.48),
      bodyPaint,
    );

    // Lower-middle horizontal legs
    canvas.drawLine(
      Offset(w * 0.18, h * 0.64),
      Offset(w * 0.08, h * 0.64),
      bodyPaint,
    );
    canvas.drawLine(
      Offset(w * 0.82, h * 0.64),
      Offset(w * 0.92, h * 0.64),
      bodyPaint,
    );

    // Bottom diagonal legs
    canvas.drawLine(
      Offset(w * 0.26, h * 0.78),
      Offset(w * 0.17, h * 0.88),
      bodyPaint,
    );
    canvas.drawLine(
      Offset(w * 0.74, h * 0.78),
      Offset(w * 0.83, h * 0.88),
      bodyPaint,
    );

    // '>' chevron inside body
    final chevron = Path()
      ..moveTo(w * 0.34, h * 0.44)
      ..lineTo(w * 0.47, h * 0.555)
      ..lineTo(w * 0.34, h * 0.67);
    canvas.drawPath(chevron, promptPaint);

    // '_' underscore inside body
    canvas.drawLine(
      Offset(w * 0.51, h * 0.67),
      Offset(w * 0.66, h * 0.67),
      promptPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TerminalBugPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

