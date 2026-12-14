import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';

/// Bottom bar: Home, Search, [+ add listing], Bookings, Profile.
/// The Bookings icon shows a badge when a booking has news (accepted, cancelled...).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with WidgetsBindingObserver {
  String? _promptedForUserKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(notificationUnreadCountProvider.notifier).refresh();
      final authed = ref.read(authControllerProvider).status ==
          AuthStatus.authenticated;
      if (authed) {
        ref.read(myBookingsProvider.notifier).refresh();
        ref.read(incomingRequestsProvider.notifier).refresh();
        ref.read(bookingsRefreshTickProvider.notifier).state++;
      }
    }
  }

  void _go(int i) => widget.navigationShell
      .goBranch(i, initialLocation: i == widget.navigationShell.currentIndex);

  void _goSearch() {
    final alreadyOnSearch = widget.navigationShell.currentIndex == 1;
    _go(1);
    if (alreadyOnSearch) {
      ref.read(searchResetTickProvider.notifier).state++;
    }
  }

  void _goBookings() {
    _go(2);
    // Refresh on tap/re-tap so booking status updates are picked up.
    ref.read(bookingsRefreshTickProvider.notifier).state++;
  }

  Future<void> _showCompleteProfilePrompt() async {
    final finish = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete your profile'),
        content: const Text(
          'Add your phone number, WhatsApp, and bio so hosts and guests can reach you easily.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Finish profile'),
          ),
        ],
      ),
    );
    if (finish == true && mounted) {
      context.push(AppRoutes.editProfile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    ref.watch(
        pushDeviceRegistrationProvider); // no-op until Firebase configured
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
    final userKey = ref.watch(currentUserKeyProvider);
    if (authed && userKey != _promptedForUserKey) {
      final profile = ref.watch(myProfileProvider).valueOrNull;
      if (profile != null) {
        _promptedForUserKey = userKey;
        final missingPhone = (profile.phoneNumber ?? '').trim().isEmpty;
        final missingName = (profile.fullName ?? '').trim().isEmpty;
        if (missingPhone || missingName) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _showCompleteProfilePrompt();
          });
        }
      }
    }
    final isAdmin = authed &&
        ref.watch(authControllerProvider.select((s) => s.user?.role)) ==
            UserRole.admin;
    final current = widget.navigationShell.currentIndex;

    void addListing() => context.push(authed
        ? AppRoutes.newListing
        : AppRoutes.loginWith(AppRoutes.newListing));

    void goHome() {
      _go(0);
      final scroll = ref.read(homeScrollControllerProvider);
      if (scroll.hasClients) {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
      refreshHome(ref);
    }

    Future<void> handleBack() async {
      final currentIndex = widget.navigationShell.currentIndex;
      if (currentIndex != 0) {
        goHome();
        return;
      }
      final shouldExit = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              contentPadding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              content: const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('Are you sure you want to close application?'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('No'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Yes'),
                ),
              ],
            ),
          ) ??
          false;
      if (shouldExit) {
        await SystemNavigator.pop();
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await handleBack();
      },
      child: Scaffold(
        body: widget.navigationShell,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
              color: p.surface, border: Border(top: BorderSide(color: p.line))),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 64,
              child: Row(children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                  selected: current == 0,
                  onTap: goHome,
                ),
                _NavItem(
                    icon: Icons.search_rounded,
                    activeIcon: Icons.search_rounded,
                    label: 'Search',
                    selected: current == 1,
                    onTap: _goSearch),
                Expanded(
                  child: Center(
                    child: Tooltip(
                      message: 'Add listing',
                      child: Material(
                        color: p.ink,
                        shape: const CircleBorder(),
                        elevation: 3,
                        shadowColor: Colors.black38,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: addListing,
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Icon(
                              Icons.add_rounded,
                              color: p.canvas,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _NavItem(
                  icon: Icons.calendar_month_outlined,
                  activeIcon: Icons.calendar_month_rounded,
                  label: 'Bookings',
                  selected: current == 2,
                  onTap: _goBookings,
                ),
                if (isAdmin)
                  _NavItem(
                    icon: Icons.admin_panel_settings_outlined,
                    activeIcon: Icons.admin_panel_settings_rounded,
                    label: 'Admin',
                    selected: false,
                    onTap: () => context.push(AppRoutes.admin),
                  ),
                _NavItem(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: 'Profile',
                  selected: current == 3,
                  onTap: () => _go(3),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.ink : p.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(selected ? activeIcon : icon, color: color, size: 26),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontSize: 11,
                        color: color,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      )),
            ),
          ),
        ]),
      ),
    );
  }
}
