import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_providers.dart';
import 'package:hamrospace/features/auth/presentation/widgets/guest_gate.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/profile/presentation/widgets/user_avatar.dart';

/// Profile hub (Airbnb style): profile card, bookings + notifications, host promo, settings, log out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final auth = ref.watch(authControllerProvider);
    if (auth.status != AuthStatus.authenticated) {
      return const GuestGate(
        icon: Icons.person_outline_rounded,
        title: 'Profile',
        message: 'Log in to see your bookings, notifications and profile.',
        from: AppRoutes.profile,
      );
    }
    final user = auth.user;
    final UserProfile? profile = ref.watch(myProfileProvider).valueOrNull;
    final unseen = ref.watch(notificationUnreadCountProvider);

    final name = profile?.displayName ?? user?.displayName ?? '';
    final email = profile?.email ?? user?.email ?? '';
    final verified = profile?.isEmailVerified ?? user?.emailVerified ?? true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unseen > 0,
              label: Text('$unseen'),
              backgroundColor: p.primary,
              child: const Icon(Icons.notifications_none_rounded),
            ),
            onPressed: () => context.push(AppRoutes.activity),
          ),
          const SizedBox(width: 4),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Profile card
            _Card(
              onTap: () => context.push(AppRoutes.viewProfile),
              child: Row(children: [
                UserAvatar(
                    name: name, imageUrl: profile?.profileImageUrl, size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: t.titleLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text('Show profile', style: t.bodyMedium),
                      ]),
                ),
                Icon(Icons.chevron_right_rounded, color: p.muted),
              ]),
            ),
            if (!verified) ...[
              const SizedBox(height: 12),
              _VerifyEmailCard(email: email),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _Shortcut(
                  icon: Icons.event_available_outlined,
                  label: 'Bookings',
                  onTap: () => context.go(AppRoutes.bookingsTab),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Shortcut(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  badge: unseen,
                  onTap: () => context.push(AppRoutes.activity),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            // Host promo
            _Card(
              onTap: () => context.push(AppRoutes.newListing),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('List your place on HamroSpace',
                            style: t.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                            'It\u2019s easy to start hosting and earn extra income.',
                            style: t.bodyMedium),
                      ]),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                      color: p.primarySoft, shape: BoxShape.circle),
                  child:
                      Icon(Icons.add_home_outlined, color: p.primarySoftText),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            _Section(children: [
              if ((profile?.role ?? user?.role) == UserRole.admin)
                _Tile(
                    icon: Icons.admin_panel_settings_outlined,
                    label: 'Admin panel',
                    onTap: () => context.push(AppRoutes.admin)),
              _Tile(
                  icon: Icons.bookmark_border_rounded,
                  label: 'Saved places',
                  onTap: () => context.push(AppRoutes.saved)),
              _Tile(
                  icon: Icons.inbox_outlined,
                  label: 'Booking requests',
                  onTap: () => context.push(AppRoutes.hostRequests)),
              _Tile(
                  icon: Icons.home_work_outlined,
                  label: 'My listings',
                  onTap: () => context.push(AppRoutes.host)),
              _Tile(
                  icon: Icons.settings_outlined,
                  label: 'Account settings',
                  onTap: () => context.push(AppRoutes.settings)),
              _Tile(
                icon: Icons.info_outline_rounded,
                label: 'About HamroSpace',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'HamroSpace',
                  applicationVersion: '0.1.0',
                  applicationLegalese: 'Rent homes. Shop local.',
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _Section(children: [
              _Tile(
                icon: Icons.logout_rounded,
                label: 'Log out',
                color: p.accent,
                showChevron: false,
                onTap: () => _confirmLogout(context, ref),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content:
            const Text('You will need to log in again to book or list places.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true) await ref.read(authControllerProvider.notifier).logout();
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
        boxShadow: [
          BoxShadow(color: p.shadow, blurRadius: 12, offset: const Offset(0, 2))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(16), child: child)),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _Card(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Badge(
          isLabelVisible: badge > 0,
          label: Text('$badge'),
          backgroundColor: p.primary,
          child: Icon(icon, size: 30, color: p.accent),
        ),
        const SizedBox(height: 12),
        Text(label, style: Theme.of(context).textTheme.titleSmall),
      ]),
    );
  }
}

class _VerifyEmailCard extends StatelessWidget {
  const _VerifyEmailCard({required this.email});
  final String email;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Verify your email', style: t.titleMedium),
        const SizedBox(height: 4),
        Text('Enter the code we sent to $email to book and list places.',
            style: t.bodyMedium),
        const SizedBox(height: 12),
        AppButton(
            label: 'Enter code',
            onPressed: () => context.push(AppRoutes.verifyEmail)),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            Divider(height: 1, indent: 52, color: p.line),
        ],
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.color,
      this.showChevron = true});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.ink;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(children: [
          Icon(icon, color: c, size: 22),
          const SizedBox(width: 14),
          Expanded(
              child: Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: c, fontSize: 15))),
          if (showChevron) Icon(Icons.chevron_right_rounded, color: p.muted),
        ]),
      ),
    );
  }
}
