import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// The HamroSpace pin-and-house mark, drawn from the reference SVG
/// (viewBox 10 0 80 98) so no asset or svg package is needed.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 30, this.pinColor, this.houseColor});

  final double height;
  final Color? pinColor;
  final Color? houseColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: height * 80 / 98,
      height: height,
      child: CustomPaint(
        painter: _LogoPainter(pin: pinColor ?? p.primary, house: houseColor ?? Colors.white),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.pin, required this.house});
  final Color pin;
  final Color house;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 80, size.height / 98);
    canvas.translate(-10, 0);

    final pinPath = Path()
      ..moveTo(50, 94)
      ..cubicTo(50, 94, 16, 62, 16, 38)
      ..arcToPoint(const Offset(84, 38), radius: const Radius.circular(34), clockwise: true)
      ..cubicTo(84, 62, 50, 94, 50, 94)
      ..close();
    canvas.drawPath(pinPath, Paint()..color = pin);

    final housePath = Path()
      ..moveTo(50, 22)
      ..lineTo(71, 39)
      ..lineTo(66, 39)
      ..lineTo(66, 57)
      ..lineTo(34, 57)
      ..lineTo(34, 39)
      ..lineTo(29, 39)
      ..close();
    canvas.drawPath(housePath, Paint()..color = house);

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(45.5, 43, 9, 14), const Radius.circular(1.5)),
      Paint()..color = pin,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.pin != pin || old.house != house;
}

/// "hamro" + "space" in brand red.
class AppWordmark extends StatelessWidget {
  const AppWordmark({super.key, this.size = 20, this.color, this.accent});
  final double size;
  final Color? color;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final base = Theme.of(context).textTheme.titleLarge!.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: -size * 0.025,
        );
    return Text.rich(TextSpan(children: [
      TextSpan(text: 'Hamro', style: base.copyWith(color: color ?? p.ink)),
      TextSpan(text: 'Space', style: base.copyWith(color: accent ?? p.primary)),
    ]));
  }
}
