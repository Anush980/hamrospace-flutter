import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_logo.dart';

/// M1 Splash. Shown while the stored session is being restored.
/// Brand surface: same crimson in light and dark.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const brand = AppPalette.light; // crimson brand surface, theme-independent
    final t = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: brand.primary,
        body: SafeArea(
          child: Stack(
            children: [
              // Logo sits at the exact screen centre so the hand-off from the native
              // launch screen is seamless; the text fades in underneath.
              Center(child: AppLogo(height: 124, pinColor: Colors.white, houseColor: brand.primary)),
              Center(
                child: Transform.translate(
                  offset: const Offset(0, 124),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'HamroSpace',
                        style: t.displayLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 40,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Rent homes. Shop local.',
                        style: t.bodyLarge?.copyWith(color: brand.primarySoft, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 72,
                child: Center(
                  child: SizedBox(
                    width: 120,
                    height: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.1, end: 1),
                        duration: AppConfig.splashMinDuration,
                        curve: Curves.easeOut,
                        builder: (_, value, __) => LinearProgressIndicator(
                          value: value,
                          minHeight: 4,
                          backgroundColor: Colors.white.withValues(alpha: 0.35),
                          valueColor: const AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
