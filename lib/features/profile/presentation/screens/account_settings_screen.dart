import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/theme/theme_mode_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_providers.dart';

/// Account settings: personal info, login & security, appearance.
class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final user = ref.watch(authControllerProvider).user;
    final mode = ref.watch(themeModeProvider);

    Widget group(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(title.toUpperCase(), style: t.labelSmall),
            ),
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: p.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(children: children),
            ),
          ]),
        );

    Widget tile(IconData icon, String label, {String? subtitle, VoidCallback? onTap, Widget? trailing}) => ListTile(
          leading: Icon(icon, color: p.ink),
          title: Text(label, style: t.titleSmall),
          subtitle: subtitle == null ? null : Text(subtitle, style: t.bodySmall),
          trailing: trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: p.muted)),
          onTap: onTap,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Account settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          group('Account', [
            tile(Icons.person_outline_rounded, 'Personal information',
                subtitle: user?.email, onTap: () => context.push(AppRoutes.editProfile)),
          ]),
          group('Login & security', [
            tile(Icons.lock_outline_rounded, 'Change password', onTap: () => context.push(AppRoutes.changePassword)),
            if (user != null && !user.emailVerified)
              tile(Icons.mark_email_unread_outlined, 'Verify email',
                  subtitle: 'Enter the code we emailed you', onTap: () => context.push(AppRoutes.verifyEmail))
            else
              tile(Icons.verified_outlined, 'Email verified', subtitle: user?.email),
          ]),
          group('Appearance', [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    backgroundColor: p.surface,
                    foregroundColor: p.ink,
                    selectedBackgroundColor: p.primarySoft,
                    selectedForegroundColor: p.primarySoftText,
                    side: BorderSide(color: p.inputBorder),
                  ),
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
