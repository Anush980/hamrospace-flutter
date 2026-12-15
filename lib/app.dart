import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/theme/theme_mode_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';

class HamroSpaceApp extends ConsumerStatefulWidget {
  const HamroSpaceApp({super.key});

  @override
  ConsumerState<HamroSpaceApp> createState() => _HamroSpaceAppState();
}

class _HamroSpaceAppState extends ConsumerState<HamroSpaceApp>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// A cheap crossfade replaces MaterialApp's built-in theme animation.
  /// Lerping ThemeData rebuilds every palette-dependent widget on every frame,
  /// which is what made the toggle feel laggy on busy screens.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  Color _overlayColor = AppPalette.light.canvas;
  bool _hasOverlay = false;
  Brightness _platformBrightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fade.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    final next = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    if (next == _platformBrightness) return;
    if (ref.read(themeModeProvider) == ThemeMode.system) {
      _startFade(_canvasFor(ThemeMode.system, _platformBrightness));
    }
    _platformBrightness = next;
  }

  Color _canvasFor(ThemeMode mode, Brightness platform) => switch (mode) {
        ThemeMode.dark => AppPalette.dark.canvas,
        ThemeMode.light => AppPalette.light.canvas,
        ThemeMode.system => platform == Brightness.dark
            ? AppPalette.dark.canvas
            : AppPalette.light.canvas,
      };

  void _startFade(Color oldCanvas) {
    if (!mounted) return;
    _overlayColor = oldCanvas;
    _hasOverlay = true;
    _fade.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    // Last-resort guard: no auth screen may remain visible once the user is
    // authenticated, even if a router redirect was missed.
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.status != AuthStatus.authenticated) return;
      final router = ref.read(routerProvider);
      final path = router.routerDelegate.currentConfiguration.uri.path;
      if (AppRoutes.authRoutes.contains(path)) router.go(AppRoutes.explore);
    });

    ref.listen<ThemeMode>(themeModeProvider, (previous, next) {
      if (previous == null || previous == next) return;
      _startFade(_canvasFor(previous, _platformBrightness));
    });

    return MaterialApp.router(
      title: 'HamroSpace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      // Switch the theme in one frame; the overlay below hides the swap.
      themeAnimationDuration: Duration.zero,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Stack(
          children: [
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
              ),
              child: child ?? const SizedBox.shrink(),
            ),
            AnimatedBuilder(
              animation: _fade,
              builder: (context, _) {
                if (!_hasOverlay || _fade.isCompleted) {
                  return const SizedBox.shrink();
                }
                final opacity = 1 - Curves.easeOutCubic.transform(_fade.value);
                if (opacity <= 0) return const SizedBox.shrink();
                return Positioned.fill(
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: opacity,
                        child: Container(color: _overlayColor),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
