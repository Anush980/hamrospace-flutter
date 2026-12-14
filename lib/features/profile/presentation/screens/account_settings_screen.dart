import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/theme/theme_mode_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';

/// Account settings: personal info, login & security, appearance.
class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final authUser = ref.watch(authControllerProvider).user;
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final mode = ref.watch(themeModeProvider);

    final name = profile?.displayName ?? authUser?.displayName;
    final phone = profile?.phoneNumber;
    final home = profile?.address;
    final personalSubtitle = [name, phone, home]
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join(', ');
    final email = profile?.email ?? authUser?.email ?? '';
    final verified = profile?.isEmailVerified ?? authUser?.emailVerified ?? false;

    Widget group(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(title, style: t.labelMedium?.copyWith(color: p.muted)),
            ),
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: p.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Divider(height: 1, indent: 56, endIndent: 16, color: p.line),
                ],
              ]),
            ),
          ]),
        );

    Widget tile(
      IconData icon,
      String label, {
      String? subtitle,
      VoidCallback? onTap,
      Widget? trailing,
    }) =>
        InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF23262E)
                        : const Color(0xFFF0F1F4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: p.muted, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: t.titleSmall),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subtitle, style: t.bodySmall?.copyWith(color: p.muted)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trailing ?? (onTap == null ? const SizedBox.shrink() : Icon(Icons.chevron_right_rounded, color: p.muted)),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Account settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          group('Account', [
            tile(
              Icons.person_outline_rounded,
              'Personal information',
              subtitle: personalSubtitle.isEmpty ? null : personalSubtitle,
              onTap: () => context.push(AppRoutes.editProfile),
            ),
          ]),
          group('Login and security', [
            tile(Icons.lock_outline_rounded, 'Change password',
                onTap: () => context.push(AppRoutes.changePassword)),
            tile(
              Icons.email_outlined,
              'Email',
              subtitle: email,
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: verified
                      ? const Color(0xFF1E6F4A).withValues(alpha: 0.14)
                      : p.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  verified ? 'Verified' : 'Not verified',
                  style: t.labelSmall?.copyWith(
                    color: verified ? const Color(0xFF3FAE78) : p.muted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ]),
          group('Appearance', [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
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
