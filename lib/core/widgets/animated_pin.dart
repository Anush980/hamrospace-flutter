import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// Fixed centre pin for "move the map under the pin" pickers.
///
/// While the map is being dragged ([lifted] = true) the pin floats up and its ground shadow
/// shrinks. When the map settles it drops back with a little bounce.
/// Place it at the centre of the map: the pin's tip sits exactly on the centre point.
class AnimatedCenterPin extends StatelessWidget {
  const AnimatedCenterPin({super.key, required this.lifted, this.color});
  final bool lifted;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: lifted ? 1 : 0),
      duration: Duration(milliseconds: lifted ? 160 : 520),
      curve: lifted ? Curves.easeOut : Curves.bounceOut,
      builder: (context, v, _) => SizedBox(
        width: 60,
        height: 4,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // ground shadow
            Container(
              width: 16 - 8 * v,
              height: 6 - 2 * v,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.30 - 0.14 * v),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            // pin: bottom tip at the centre, floats up while dragging
            Positioned(
              bottom: 2 + 22 * v,
              child: PinGlyph(color: color ?? p.primary, height: 50),
            ),
          ],
        ),
      ),
    );
  }
}


/// Slim teardrop pin (same shape language as the app logo). Tip at the bottom centre.
class PinGlyph extends StatelessWidget {
  const PinGlyph({super.key, required this.color, this.height = 46});
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: height * 0.6,
        height: height,
        child: CustomPaint(painter: _PinPainter(color)),
      );
}

class _PinPainter extends CustomPainter {
  _PinPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w / 2;
    final path = Path()
      ..moveTo(w / 2, h)
      ..cubicTo(w / 2, h, 0, h * 0.64, 0, r)
      ..arcToPoint(Offset(w, r), radius: Radius.circular(r), clockwise: true)
      ..cubicTo(w, h * 0.64, w / 2, h, w / 2, h)
      ..close();
    canvas.drawShadow(path, Colors.black, 3, true);
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.9)
        ..isAntiAlias = true,
    );
    canvas.drawCircle(Offset(w / 2, r), r * 0.36, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.color != color;
}
