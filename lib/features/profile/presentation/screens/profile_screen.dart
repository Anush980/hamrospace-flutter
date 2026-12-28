import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/theme/theme_mode_controller.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/report_sheet.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/profile/presentation/widgets/user_avatar.dart';

/// Profile hub. Logged-out users see a welcome + public links + appearance.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth.status != AuthStatus.authenticated) {
      return const _LoggedOutProfile();
    }
    return const _LoggedInProfile();
  }
}

class _LoggedOutProfile extends ConsumerWidget {
  const _LoggedOutProfile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final mode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome to HamroSpace', style: t.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Log in to book places, save favourites and list your own.',
                  style: t.bodyMedium?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Create account',
                        variant: AppButtonVariant.secondary,
                        onPressed: () =>
                            context.push(AppRoutes.registerWith(AppRoutes.profile)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: 'Log in',
                        onPressed: () =>
                            context.push(AppRoutes.loginWith(AppRoutes.profile)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _GroupTitle('Support'),
          const SizedBox(height: 10),
          _Group(children: [
            _NavRow(
              icon: Icons.help_outline_rounded,
              label: 'Help centre',
              onTap: () => context.push(AppRoutes.helpCentre),
            ),
            _NavRow(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Contact us',
              onTap: () => context.push(AppRoutes.contactUs),
            ),
            _NavRow(
              icon: Icons.info_outline_rounded,
              label: 'About HamroSpace',
              onTap: () => context.push(AppRoutes.about),
            ),
          ]),
          const SizedBox(height: 24),
          const _GroupTitle('Appearance'),
          const SizedBox(height: 10),
          _Card(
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
                onSelectionChanged: (s) =>
                    ref.read(themeModeProvider.notifier).set(s.first),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const _GroupTitle('Legal'),
          const SizedBox(height: 10),
          _Group(children: [
            _NavRow(
              icon: Icons.description_outlined,
              label: 'Terms and conditions',
              onTap: () => context.push(AppRoutes.terms),
            ),
            _NavRow(
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy policy',
              onTap: () => context.push(AppRoutes.privacy),
            ),
          ]),
        ],
      ),
    );
  }
}

class _LoggedInProfile extends ConsumerWidget {
  const _LoggedInProfile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final UserProfile? profile = ref.watch(myProfileProvider).valueOrNull;
    final unseen = ref.watch(notificationUnreadCountProvider);
    final name = profile?.displayName ?? user?.displayName ?? '';
    final isAdmin = (profile?.role ?? user?.role) == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.notifications),
            icon: Badge(
              isLabelVisible: unseen > 0,
              label: Text('$unseen'),
              backgroundColor: context.palette.primary,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myProfileProvider);
          try {
            await ref.read(myProfileProvider.future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _Card(
              onTap: () => context.push(AppRoutes.viewProfile),
              child: Row(
                children: [
                  UserAvatar(name: name, imageUrl: profile?.profileImageUrl, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text('View profile', style: t.bodyMedium?.copyWith(color: p.muted)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.muted),
                ],
              ),
            ),
            if (isAdmin) ...[
              const SizedBox(height: 16),
              _Card(
                onTap: () => context.push(AppRoutes.admin),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.admin_panel_settings_outlined,
                        color: p.primarySoftText,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Admin Panel', style: t.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            'Manage users, listings, reviews, refunds & alerts',
                            style: t.bodySmall?.copyWith(color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('List your place', style: t.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Start hosting and earn extra income.',
                    style: t.bodyMedium?.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Start',
                    onPressed: () => context.push(AppRoutes.newListing),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _Group(children: [
              _NavRow(
                icon: Icons.bookmark_border_rounded,
                label: 'Saved places',
                onTap: () => context.push(AppRoutes.saved),
              ),
              _NavRow(
                icon: Icons.home_work_outlined,
                label: 'My listings',
                onTap: () => context.push(AppRoutes.host),
              ),
              _NavRow(
                icon: Icons.mail_outline_rounded,
                label: 'Inquiries',
                onTap: () => context.push(AppRoutes.inquiries),
              ),
              _NavRow(
                icon: Icons.handyman_outlined,
                label: 'My home services',
                onTap: () => context.push(AppRoutes.myHomeServices),
              ),
              _NavRow(
                icon: Icons.settings_outlined,
                label: 'Account settings',
                onTap: () => context.push(AppRoutes.settings),
              ),
            ]),
            const SizedBox(height: 16),
            const _GroupTitle('Support'),
            const SizedBox(height: 10),
            _Group(children: [
              _NavRow(
                icon: Icons.help_outline_rounded,
                label: 'Help centre',
                onTap: () => context.push(AppRoutes.helpCentre),
              ),
              _NavRow(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Contact us',
                onTap: () => context.push(AppRoutes.contactUs),
              ),
              _NavRow(
                icon: Icons.bug_report_outlined,
                label: 'Report an app issue',
                onTap: () => _showAppReportSheet(context, ref),
              ),
              _NavRow(
                icon: Icons.info_outline_rounded,
                label: 'About HamroSpace',
                onTap: () => context.push(AppRoutes.about),
              ),
            ]),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => _confirmLogout(context, ref),
                style: TextButton.styleFrom(
                  foregroundColor: p.muted,
                  minimumSize: const Size(44, 44),
                ),
                child: const Text('Log out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to access your account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      await ref.read(authControllerProvider.notifier).logout();
      if (context.mounted) context.go(AppRoutes.explore);
      messenger.showSnackBar(
        const SnackBar(content: Text('Logged out successfully')),
      );
    }
  }

  Future<void> _showAppReportSheet(BuildContext context, WidgetRef ref) {
    const topics = <(String, String)>[
      ('APP_CRASH_OR_FREEZE', 'App crashes or freezes'),
      ('BOOKING_OR_PAYMENT_ISSUE', 'Booking or payment issue'),
      ('MAP_OR_LOCATION_ISSUE', 'Map or location not working'),
      ('NOTIFICATION_ISSUE', 'Notifications not arriving'),
      ('LOGIN_OR_ACCOUNT_ISSUE', 'Login or account problem'),
      ('UI_OR_DISPLAY_BUG', 'UI or display bug'),
      ('OTHER', 'Other'),
    ];
    return ReportSheet.show(
      context,
      title: 'Report an app issue',
      subtitle: 'Select what went wrong and add details if helpful.',
      topics: topics,
      onSubmit: (topic, message) => guard(
        () => ref.read(apiClientProvider).post(
              '/v1/reports/app',
              body: {
                'topic': topic,
                if (message != null) 'message': message,
                'platform': defaultTargetPlatform.name.toUpperCase(),
              },
              parse: (_) {},
            ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.palette.muted,
            ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(height: 1, indent: 72, endIndent: 16, color: p.line),
          ],
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.iconContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: p.muted),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(label, style: t.titleSmall)),
              Icon(Icons.chevron_right_rounded, color: p.muted, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: onTap,
        child: Container(
          padding: padding ?? const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          child: child,
        ),
      ),
    );
  }
}
