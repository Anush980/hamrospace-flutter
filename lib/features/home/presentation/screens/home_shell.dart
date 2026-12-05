import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';

/// Bottom bar: Home, Search, [+ add listing], Bookings, Profile.
/// The Bookings icon shows a badge when a booking has news (accepted, cancelled...).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> with WidgetsBindingObserver {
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
    }
  }

  void _go(int i) => widget.navigationShell.goBranch(i,
      initialLocation: i == widget.navigationShell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    ref.watch(pushDeviceRegistrationProvider); // no-op until Firebase configured
    final unseen = ref.watch(notificationUnreadCountProvider);
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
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

    return Scaffold(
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
                  onTap: () => _go(1)),
              Expanded(
                child: Center(
                  child: Tooltip(
                    message: 'Add listing',
                    child: Material(
                      color: p.muted,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: addListing,
                        child: const SizedBox(
                            width: 50,
                            height: 50,
                            child: Icon(Icons.add_rounded,
                                color: Colors.white, size: 30)),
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
                badge: unseen,
                onTap: () => _go(2),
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
    this.badge = 0,
  });
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.accent : p.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            backgroundColor: p.primary,
            child: Icon(selected ? activeIcon : icon, color: color, size: 26),
          ),
          const SizedBox(height: 3),
          Text(label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    color: color,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  )),
        ]),
      ),
    );
  }
}
