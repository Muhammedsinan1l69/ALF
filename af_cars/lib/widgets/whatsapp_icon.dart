import 'package:flutter/material.dart';

/// WhatsApp brand glyph: a filled speech bubble with a phone handset.
///
/// Material's icon font has no brand glyphs, so this widget paints the
/// classic WhatsApp look (green bubble + white handset) with [CustomPaint].
/// It works in both light and dark mode and at any size.
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({
    super.key,
    this.size = 22,
    this.color = whatsappGreen,
    this.foregroundColor = Colors.white,
  });

  /// Official WhatsApp brand green.
  static const Color whatsappGreen = Color(0xFF25D366);

  final double size;
  final Color color;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WhatsAppPainter(color: color),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: 0.52,
            heightFactor: 0.52,
            child: FittedBox(
              child: Icon(
                Icons.phone_in_talk,
                color: foregroundColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WhatsAppPainter extends CustomPainter {
  const _WhatsAppPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final radius = w * 0.22;

    // Speech bubble body (slightly squarish, like the WhatsApp mark).
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.08, h * 0.13, w * 0.84, h * 0.70),
          Radius.circular(radius),
        ),
      );

    // Small tail at the bottom-left, pointing at the sender.
    final tail = Path()
      ..moveTo(w * 0.30, h * 0.78)
      ..lineTo(w * 0.52, h * 0.78)
      ..lineTo(w * 0.30, h * 0.93)
      ..close();

    canvas.drawPath(
      Path.combine(PathOperation.union, body, tail),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _WhatsAppPainter oldDelegate) =>
      oldDelegate.color != color;
}
