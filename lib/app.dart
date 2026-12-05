import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/theme/theme_mode_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';

class HamroSpaceApp extends ConsumerWidget {
  const HamroSpaceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Last-resort guard: no auth screen may remain visible once the user is
    // authenticated, even if a router redirect was missed.
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.status != AuthStatus.authenticated) return;
      final router = ref.read(routerProvider);
      final path = router.routerDelegate.currentConfiguration.uri.path;
      if (AppRoutes.authRoutes.contains(path)) router.go(AppRoutes.explore);
    });

    return MaterialApp.router(
      title: 'HamroSpace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
