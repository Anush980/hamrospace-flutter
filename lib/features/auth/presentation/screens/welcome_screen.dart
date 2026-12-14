import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/storage/welcome_flag.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_logo.dart';

/// M2 Welcome.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _seen(WidgetRef ref) =>
      WelcomeFlag.markSeen(ref.read(sharedPreferencesProvider));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final height = MediaQuery.sizeOf(context).height;
    final heroHeight = (height * 0.5).clamp(260.0, 470.0);

    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: heroHeight,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _MapPainter(p))),
                  const _Pin(left: 0.18, top: 0.22, label: 'Rs 7.5k'),
                  const _Pin(left: 0.58, top: 0.36, label: 'Rs 18k', selected: true),
                  const _Pin(left: 0.32, top: 0.62, label: 'Rs 12k'),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 24, top: 16),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const AppLogo(height: 30),
                        const SizedBox(width: 8),
                        const AppWordmark(size: 20),
                      ]),
                    ),
                  ),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12, top: 8),
                        child: IconButton.filled(
                          tooltip: 'Skip',
                          style: IconButton.styleFrom(
                            backgroundColor: p.surface,
                            foregroundColor: p.ink,
                          ),
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _seen(ref);
                            context.go(AppRoutes.explore);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Find your space, close to home', style: t.headlineLarge),
                    const SizedBox(height: 8),
                    Text('Rooms, flats and houses near you, from hosts you can trust.',
                        style: t.bodyLarge),
                    const SizedBox(height: 20),
                    Row(children: [
                      _Dot(active: true, color: p.primary),
                      const SizedBox(width: 6),
                      _Dot(color: p.line),
                      const SizedBox(width: 6),
                      _Dot(color: p.line),
                    ]),
                    const SizedBox(height: 24),
                    AppButton(
                      label: 'Get started',
                      onPressed: () {
                        _seen(ref);
                        context.push(AppRoutes.register);
                      },
                    ),
                    const SizedBox(height: 8),
                    AppButton(
                      label: 'I already have an account',
                      variant: AppButtonVariant.ghost,
                      onPressed: () {
                        _seen(ref);
                        context.push(AppRoutes.login);
                      },
                    ),
                    AppButton(
                      label: 'Browse places first',
                      variant: AppButtonVariant.ghost,
                      onPressed: () {
                        _seen(ref);
                        context.go(AppRoutes.explore);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, this.active = false});
  final Color color;
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
        width: active ? 22 : 6,
        height: 6,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      );
}

class _Pin extends StatelessWidget {
  const _Pin({required this.left, required this.top, required this.label, this.selected = false});
  final double left;
  final double top;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, c) => Stack(children: [
          Positioned(
            left: c.maxWidth * left,
            top: c.maxHeight * top,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? p.primary : p.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.inputBorder),
                boxShadow: const [
                  BoxShadow(color: Color(0x2E000000), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : p.ink,
                    ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Stylised map from the reference (viewBox 400x480, "slice" fit).
class _MapPainter extends CustomPainter {
  _MapPainter(this.p);
  final AppPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = p.mapBg);

    final scale = math.max(size.width / 400, size.height / 480);
    canvas.save();
    canvas.translate((size.width - 400 * scale) / 2, (size.height - 480 * scale) / 2);
    canvas.scale(scale);

    final park = Paint()..color = p.mapPark;
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(30, 50, 120, 90), const Radius.circular(12)), park);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(250, 300, 120, 100), const Radius.circular(12)), park);

    final road = Paint()
      ..color = p.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final path = Path()
      ..moveTo(0, 240)
      ..cubicTo(100, 210, 200, 270, 400, 220)
      ..moveTo(200, 0)
      ..cubicTo(215, 160, 175, 320, 215, 480)
      ..moveTo(0, 100)
      ..lineTo(400, 170)
      ..moveTo(0, 400)
      ..lineTo(400, 350);
    canvas.drawPath(path, road);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.p != p;
}
