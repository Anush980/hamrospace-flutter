import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';

/// Notifications inbox backed by the backend (important + promotional).
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(notificationPermissionServiceProvider).requestIfNeeded();
      ref.read(notificationCategoryFilterProvider.notifier).state = null;
      ref.read(notificationsProvider.notifier).refresh();
      ref.read(notificationUnreadCountProvider.notifier).refresh();
    });
  }

  void _selectTab(int index) {
    final authed = ref.read(currentUserKeyProvider) != null;
    if (!authed) return; // guests see public promos only
    final category = switch (index) {
      1 => NotificationCategory.important,
      2 => NotificationCategory.promotional,
      _ => null,
    };
    ref.read(notificationCategoryFilterProvider.notifier).state = category;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final unread = ref.watch(notificationUnreadCountProvider);
    final authed = ref.watch(currentUserKeyProvider) != null;

    return DefaultTabController(
      length: authed ? 3 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          actions: [
            if (authed && unread > 0)
              TextButton(
                onPressed: () =>
                    ref.read(notificationsProvider.notifier).markAllAsRead(),
                child: const Text('Mark all read'),
              ),
          ],
          bottom: TabBar(
            onTap: _selectTab,
            labelColor: p.primary,
            indicatorColor: p.primary,
            tabs: [
              if (authed) const Tab(text: 'All'),
              if (authed) const Tab(text: 'Important'),
              Tab(text: authed ? 'Promotional' : 'Announcements'),
            ],
          ),
        ),
        body: const _NotificationList(),
      ),
    );
  }
}

class _NotificationList extends ConsumerWidget {
  const _NotificationList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsProvider);
    final notifier = ref.read(notificationsProvider.notifier);

    return PagedList<AppNotification>(
      state: state,
      onRefresh: () async {
        await notifier.refresh();
        await ref.read(notificationUnreadCountProvider.notifier).refresh();
      },
      onLoadMore: notifier.loadMore,
      spacing: 10,
      empty: const EmptyView(
        icon: Icons.notifications_none_rounded,
        title: 'No notifications yet',
        message: 'Important updates and offers will show up here.',
      ),
      itemBuilder: (context, n) => _NotificationTile(
        notification: n,
        onTap: () => _open(context, ref, n),
      ),
    );
  }

  void _open(BuildContext context, WidgetRef ref, AppNotification n) {
    final authed = ref.read(currentUserKeyProvider) != null;
    if (authed && !n.read) {
      ref.read(notificationsProvider.notifier).markAsRead(n.id);
    }
    if (n.referenceType == 'BOOKING' && n.referenceId != null && n.referenceId!.isNotEmpty) {
      context.push(AppRoutes.booking(n.referenceId!));
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});
  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final n = notification;
    final (icon, tint, bg) = _style(p, n);

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: n.read ? p.line : p.accent),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, color: tint, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(n.title, style: t.titleSmall)),
                    if (n.createdAt != null)
                      Text(_timeLabel(n.createdAt!), style: t.bodySmall),
                  ]),
                  const SizedBox(height: 4),
                  Text(n.message, style: t.bodyMedium),
                  const SizedBox(height: 6),
                  _CategoryChip(category: n.category),
                ]),
              ),
              if (!n.read)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  static (IconData, Color, Color) _style(AppPalette p, AppNotification n) {
    if (n.category == NotificationCategory.promotional) {
      return (Icons.local_offer_rounded, p.accent, p.primarySoft);
    }
    return switch (n.type) {
      NotificationType.bookingConfirmed => (Icons.check_circle_rounded, p.verified, p.verifiedBg),
      NotificationType.bookingAccepted => (Icons.thumb_up_alt_rounded, p.verified, p.verifiedBg),
      NotificationType.bookingRequested => (Icons.hourglass_top_rounded, p.muted, p.surfaceAlt),
      NotificationType.bookingRejected => (Icons.block_rounded, p.error, p.primarySoft),
      NotificationType.bookingCancelled => (Icons.cancel_rounded, p.error, p.primarySoft),
      NotificationType.bookingCompleted => (Icons.star_rounded, p.verified, p.verifiedBg),
      NotificationType.bookingCheckedIn => (Icons.login_rounded, p.verified, p.verifiedBg),
      NotificationType.bookingNoShow => (Icons.person_off_rounded, p.error, p.primarySoft),
      NotificationType.bookingPaymentRequired => (Icons.payments_rounded, p.accent, p.primarySoft),
      _ => (Icons.notifications_rounded, p.accent, p.primarySoft),
    };
  }

  static String _timeLabel(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return formatDate(dt);
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});
  final NotificationCategory category;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isImportant = category == NotificationCategory.important;
    final label = isImportant ? 'Important' : 'Promotional';
    final color = isImportant ? p.verified : p.accent;
    final bg = isImportant ? p.verifiedBg : p.primarySoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}
