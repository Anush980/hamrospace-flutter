import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final filter = ref.watch(notificationCategoryFilterProvider);
    final state = ref.watch(notificationsProvider);
    final notifier = ref.read(notificationsProvider.notifier);

    final items = [...state.items]..sort((a, b) {
        final at = a.createdAt;
        final bt = b.createdAt;
        if (at == null && bt == null) return 0;
        if (at == null) return 1;
        if (bt == null) return -1;
        return bt.compareTo(at);
      });

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.ink,
          backgroundColor: p.surface,
          onRefresh: notifier.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TopBar(
                        onBack: () => context.pop(),
                        onMarkAllRead: notifier.markAllAsRead,
                      ),
                      const SizedBox(height: 18),
                      _FilterChips(
                        selected: filter,
                        onSelected: (v) {
                          ref
                              .read(notificationCategoryFilterProvider.notifier)
                              .state = v;
                          ref.invalidate(notificationsProvider);
                        },
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              if (state.loading && items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: p.ink),
                  ),
                )
              else if (state.failure != null && items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(
                    failure: state.failure!,
                    onRetry: notifier.refresh,
                  ),
                )
              else if (items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _NotificationCard(
                      item: items[i],
                      onTap: () => _open(context, ref, items[i]),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 24 + MediaQuery.paddingOf(context).bottom,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static void _open(BuildContext context, WidgetRef ref, AppNotification n) {
    if (!n.read) {
      ref.read(notificationsProvider.notifier).markAsRead(n.id);
    }
    final refId = n.referenceId;
    if (refId == null || refId.isEmpty) return;
    // Q&A notifications point at the listing; open it straight on the questions section.
    final isQuestion = n.type == NotificationType.questionAsked ||
        n.type == NotificationType.questionReplied ||
        n.referenceType?.toUpperCase() == 'LISTING';
    if (isQuestion) {
      context.push(AppRoutes.listing(refId, focusQuestions: true));
      return;
    }
    final isBooking = n.referenceType == null ||
        n.referenceType!.toUpperCase() == 'BOOKING' ||
        n.type.name.startsWith('booking');
    if (!isBooking) return;
    final asHost = n.type == NotificationType.bookingRequested;
    context.push(AppRoutes.booking(refId, host: asHost));
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack, required this.onMarkAllRead});
  final VoidCallback onBack;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        _IconBtn(
          icon: Icons.arrow_back_rounded,
          label: 'Go back',
          onTap: onBack,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Notifications',
            style: t.titleLarge?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        TextButton(
          onPressed: onMarkAllRead,
          style: TextButton.styleFrom(
            foregroundColor: p.muted,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          child: const Text('Mark all read'),
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        onPressed: onTap,
        tooltip: label,
        icon: Icon(icon, color: p.ink, size: 22),
        style: IconButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});
  final NotificationCategory? selected;
  final ValueChanged<NotificationCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget chip(String label, NotificationCategory? value) {
      final active = selected == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          button: true,
          selected: active,
          label: '$label filter',
          child: Material(
            color: active ? p.ink : p.surfaceAlt,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              onTap: () => onSelected(value),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TextStyle(
                    color: active ? p.canvas : p.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('All', null),
          chip('Bookings', NotificationCategory.important),
          chip('Offers', NotificationCategory.promotional),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatefulWidget {
  const _NotificationCard({required this.item, required this.onTap});
  final AppNotification item;
  final VoidCallback onTap;

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final onTap = widget.onTap;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final action = _actionLabel(item);
    return Semantics(
      button: true,
      label: '${item.title}. ${item.message}',
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!item.read) ...[
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 6, right: 10),
                        decoration: BoxDecoration(
                          color: p.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    Expanded(
                      child: Text(
                        item.title,
                        style: t.titleSmall?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _timeAgo(item.createdAt),
                      style: t.bodySmall?.copyWith(
                        color: p.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: EdgeInsets.only(left: item.read ? 0 : 18),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final style = t.bodyMedium?.copyWith(
                      color: p.muted,
                      height: 1.45,
                    );
                    final painter = TextPainter(
                      text: TextSpan(text: item.message, style: style),
                      maxLines: 2,
                      textDirection: Directionality.of(context),
                      textScaler: MediaQuery.textScalerOf(context),
                    )..layout(maxWidth: constraints.maxWidth);
                    final canExpand = painter.didExceedMaxLines;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.message,
                          maxLines: _expanded ? null : 2,
                          overflow: _expanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: style,
                        ),
                        if (canExpand)
                          InkWell(
                            onTap: () => setState(() => _expanded = !_expanded),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 2, vertical: 2),
                              child: Text(
                                _expanded ? 'Show less' : 'Read more',
                                style: t.bodySmall?.copyWith(
                                  color: p.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  }),
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: EdgeInsets.only(left: item.read ? 0 : 18),
                    child: Text(
                      action,
                      style: t.bodyMedium?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String? _actionLabel(AppNotification n) {
    switch (n.type) {
      case NotificationType.bookingAccepted:
      case NotificationType.bookingPaymentRequired:
        return 'Pay now →';
      case NotificationType.bookingRequested:
        return 'Review →';
      default:
        return null;
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Icon(Icons.notifications_none_rounded, color: p.muted),
          ),
          const SizedBox(height: 16),
          Text(
            "You're all caught up.",
            style: t.titleMedium?.copyWith(color: p.ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'New booking and offer updates will show up here.',
            style: t.bodyMedium?.copyWith(color: p.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

String _timeAgo(DateTime? date) {
  if (date == null) return '';
  final now = DateTime.now();
  final diff = now.difference(date);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  final weeks = (diff.inDays / 7).floor();
  if (weeks < 5) return '${weeks}w';
  final months = (diff.inDays / 30).floor();
  if (months < 12) return '${months}mo';
  return '${(diff.inDays / 365).floor()}y';
}
