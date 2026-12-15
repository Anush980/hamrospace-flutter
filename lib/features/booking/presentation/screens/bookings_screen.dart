import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/guest_gate.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/utils/booking_actions.dart';
import 'package:hamrospace/features/booking/presentation/widgets/booking_card.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';

/// Bookings tab: My requests (guest) + Received (host).
class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  int _tab = 0; // 0 = my requests, 1 = received
  final PageController _pageController = PageController();
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    // Periodically refresh to pick up booking status updates.
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
    // Initial refresh after first frame to catch updates made elsewhere.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    setState(() => _tab = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  void _refresh() {
    final authed = ref.read(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
    if (!authed) return;
    ref.read(myBookingsProvider.notifier).refresh();
    ref.read(incomingRequestsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(bookingsRefreshTickProvider, (prev, next) {
      if (prev != next) _refresh();
    });
    ref.listen<int>(notificationUnreadCountProvider, (prev, next) {
      if (prev != null && next > prev) _refresh();
    });
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
    if (!authed) {
      return const GuestGate(
        icon: Icons.event_available_outlined,
        title: 'Bookings',
        heading: 'Log in to see your bookings',
        message: 'Your trips and booking requests will appear here.',
        from: AppRoutes.bookingsTab,
      );
    }

    final p = context.palette;
    final unseen = ref.watch(notificationUnreadCountProvider);
    final pendingReceived = ref
        .watch(incomingRequestsProvider)
        .items
        .where((b) => b.status.name == 'requested')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bookings'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unseen > 0,
              label: Text('$unseen'),
              backgroundColor: p.primary,
              child: const Icon(Icons.notifications_none_rounded),
            ),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: _TopTab(
                    label: 'My requests',
                    selected: _tab == 0,
                    onTap: () => _goToTab(0),
                  ),
                ),
                Expanded(
                  child: _TopTab(
                    label: 'Received',
                    selected: _tab == 1,
                    showDot: pendingReceived > 0,
                    onTap: () => _goToTab(1),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: p.line),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                if (_tab != index) setState(() => _tab = index);
              },
              children: const [
                _MyRequests(),
                _ReceivedRequests(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopTab extends StatelessWidget {
  const _TopTab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.showDot = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(top: 10, bottom: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? p.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: t.titleSmall?.copyWith(
                color: selected ? p.ink : p.muted,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            if (showDot) ...[
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: p.error, shape: BoxShape.circle),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _GuestFilter { all, pending, accepted, confirmed, paid, checkedOut }

enum _GuestSort { newest, soonestMoveIn, highestRent, lowestRent }

enum _HostFilter { all, accepted, confirmed, checkedOut, declined }

class _MyRequests extends ConsumerStatefulWidget {
  const _MyRequests();

  @override
  ConsumerState<_MyRequests> createState() => _MyRequestsState();
}

class _MyRequestsState extends ConsumerState<_MyRequests> {
  _GuestFilter _filter = _GuestFilter.all;
  _GuestSort _sort = _GuestSort.newest;
  final Set<String> _callingIds = <String>{};
  final Set<String> _navigatingIds = <String>{};

  Future<void> _handleCallHost(BookingSummary b) async {
    if (_callingIds.contains(b.id)) return;
    setState(() => _callingIds.add(b.id));
    try {
      await callBookingHost(
        context,
        ref,
        bookingId: b.id,
        ownerPhone: b.ownerPhone,
      );
    } finally {
      if (mounted) setState(() => _callingIds.remove(b.id));
    }
  }

  Future<void> _handleNavigate(BookingSummary b) async {
    if (_navigatingIds.contains(b.id)) return;
    setState(() => _navigatingIds.add(b.id));
    try {
      await navigateToBookingLocation(
        context,
        ref,
        bookingId: b.id,
        listingId: b.listingId,
        latitude: b.listingLatitude,
        longitude: b.listingLongitude,
      );
    } finally {
      if (mounted) setState(() => _navigatingIds.remove(b.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myBookingsProvider);
    final notifier = ref.read(myBookingsProvider.notifier);

    bool isPaid(BookingSummary b) =>
        b.status == BookingStatus.paid ||
        b.status == BookingStatus.confirmed ||
        b.status == BookingStatus.checkedIn;

    final all = [...state.items];
    int countFor(_GuestFilter f) => switch (f) {
          _GuestFilter.all => all.length,
          _GuestFilter.pending => all
              .where((b) =>
                  b.status == BookingStatus.requested ||
                  b.status == BookingStatus.pending)
              .length,
          _GuestFilter.accepted =>
            all.where((b) => b.status == BookingStatus.accepted).length,
          _GuestFilter.confirmed =>
            all.where((b) => b.status == BookingStatus.confirmed).length,
          _GuestFilter.paid => all.where(isPaid).length,
          _GuestFilter.checkedOut =>
            all.where((b) => b.status == BookingStatus.completed).length,
        };

    final filtered = all
        .where((b) => switch (_filter) {
              _GuestFilter.all => true,
              _GuestFilter.pending => b.status == BookingStatus.requested ||
                  b.status == BookingStatus.pending,
              _GuestFilter.accepted => b.status == BookingStatus.accepted,
              _GuestFilter.confirmed => b.status == BookingStatus.confirmed,
              _GuestFilter.paid => isPaid(b),
              _GuestFilter.checkedOut => b.status == BookingStatus.completed,
            })
        .toList();

    int ts(BookingSummary b) =>
        (b.createdAt ?? DateTime(2000)).millisecondsSinceEpoch;
    int moveIn(BookingSummary b) =>
        (b.moveInDate ?? DateTime(2100)).millisecondsSinceEpoch;
    filtered.sort((a, b) => switch (_sort) {
          _GuestSort.newest => ts(b).compareTo(ts(a)),
          _GuestSort.soonestMoveIn => moveIn(a).compareTo(moveIn(b)),
          _GuestSort.highestRent =>
            (b.monthlyRent ?? 0).compareTo(a.monthlyRent ?? 0),
          _GuestSort.lowestRent =>
            (a.monthlyRent ?? 0).compareTo(b.monthlyRent ?? 0),
        });

    return Column(
      children: [
        _FilterBar<_GuestFilter>(
          items: const [
            (value: _GuestFilter.all, label: 'All'),
            (value: _GuestFilter.pending, label: 'Pending'),
            (value: _GuestFilter.accepted, label: 'Accepted'),
            (value: _GuestFilter.confirmed, label: 'Confirmed'),
            (value: _GuestFilter.paid, label: 'Active'),
            (value: _GuestFilter.checkedOut, label: 'Checked out'),
          ],
          selected: _filter,
          countFor: countFor,
          onSelected: (v) => setState(() => _filter = v),
          onSort: () => _showSort(context),
        ),
        Expanded(
          child: PagedList<BookingSummary>(
            state: state.copyWith(items: filtered),
            onRefresh: notifier.refresh,
            onLoadMore: notifier.loadMore,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            empty: EmptyView(
              icon: Icons.event_available_outlined,
              title: _emptyTitle(_filter),
              message: _emptyMessage(_filter),
            ),
            itemBuilder: (context, b) => BookingCard(
              booking: b,
              onTap: () => context.push(AppRoutes.booking(b.id)),
              onPay: () => context.push(AppRoutes.booking(b.id)),
              onCallHost: () => _handleCallHost(b),
              onNavigate: () => _handleNavigate(b),
              callingHost: _callingIds.contains(b.id),
              navigating: _navigatingIds.contains(b.id),
            ),
          ),
        ),
      ],
    );
  }

  String _emptyTitle(_GuestFilter f) => switch (f) {
        _GuestFilter.all => 'No booking requests',
        _GuestFilter.pending => 'No pending requests',
        _GuestFilter.accepted => 'No accepted requests',
        _GuestFilter.confirmed => 'No confirmed bookings',
        _GuestFilter.paid => 'No active bookings',
        _GuestFilter.checkedOut => 'No checked-out stays',
      };

  String _emptyMessage(_GuestFilter f) => switch (f) {
        _GuestFilter.all => 'Places you request or book will appear here.',
        _GuestFilter.pending =>
          'Requests waiting for host response will appear here.',
        _GuestFilter.accepted =>
          'Accepted requests ready for payment will appear here.',
        _GuestFilter.confirmed =>
          'Confirmed bookings will appear here.',
        _GuestFilter.paid =>
          'Confirmed, paid, and checked-in bookings will appear here.',
        _GuestFilter.checkedOut =>
          'Past stays you have checked out from will appear here.',
      };

  Future<void> _showSort(BuildContext context) async {
    final p = context.palette;
    final picked = await showModalBottomSheet<_GuestSort>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                title: Text('Sort by',
                    style: Theme.of(ctx).textTheme.titleMedium)),
            for (final e in const [
              (v: _GuestSort.newest, label: 'Newest'),
              (v: _GuestSort.soonestMoveIn, label: 'Soonest move-in'),
              (v: _GuestSort.highestRent, label: 'Highest rent'),
              (v: _GuestSort.lowestRent, label: 'Lowest rent'),
            ])
              ListTile(
                title: Text(e.label),
                trailing: _sort == e.v
                    ? Icon(Icons.check_rounded, color: p.ink)
                    : null,
                onTap: () => Navigator.pop(ctx, e.v),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _sort = picked);
  }
}

class _ReceivedRequests extends ConsumerStatefulWidget {
  const _ReceivedRequests();

  @override
  ConsumerState<_ReceivedRequests> createState() => _ReceivedRequestsState();
}

class _ReceivedRequestsState extends ConsumerState<_ReceivedRequests> {
  _HostFilter _filter = _HostFilter.all;
  _GuestSort _sort = _GuestSort.newest;
  final Set<String> _callingGuestIds = {};
  final Set<String> _messagingGuestIds = {};

  Future<void> _callGuest(BookingSummary b) async {
    if (_callingGuestIds.contains(b.id)) return;
    setState(() => _callingGuestIds.add(b.id));
    try {
      final detail = await ref.read(bookingDetailProvider(b.id).future);
      if (!mounted) return;
      final phone = (detail.guestPhone ?? '').trim();
      if (phone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Guest contact is not available yet.')),
        );
        return;
      }
      await launchContactUri(
        context,
        Uri(scheme: 'tel', path: phone),
        'Could not open phone dialer.',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load guest contact.')),
        );
      }
    } finally {
      if (mounted) setState(() => _callingGuestIds.remove(b.id));
    }
  }

  Future<void> _messageGuest(BookingSummary b) async {
    if (_messagingGuestIds.contains(b.id)) return;
    setState(() => _messagingGuestIds.add(b.id));
    try {
      final summaryWhatsapp = (b.guestWhatsapp ?? '').trim();
      if (summaryWhatsapp.isNotEmpty) {
        await launchContactUri(
          context,
          whatsappUri(summaryWhatsapp),
          'Could not open WhatsApp.',
        );
        return;
      }
      final detail = await ref.read(bookingDetailProvider(b.id).future);
      if (!mounted) return;
      final whatsapp = (detail.guestWhatsapp ?? '').trim();
      if (whatsapp.isNotEmpty) {
        await launchContactUri(
          context,
          whatsappUri(whatsapp),
          'Could not open WhatsApp.',
        );
        return;
      }
      final phone = (detail.guestPhone ?? '').trim();
      if (phone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Guest contact is not available yet.')),
        );
        return;
      }
      await launchContactUri(
        context,
        Uri(scheme: 'sms', path: phone),
        'Could not open messaging app.',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load guest contact.')),
        );
      }
    } finally {
      if (mounted) setState(() => _messagingGuestIds.remove(b.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(incomingRequestsProvider);
    final notifier = ref.read(incomingRequestsProvider.notifier);

    final all = [...state.items];
    bool isNew(BookingSummary b) =>
        b.status == BookingStatus.requested ||
        b.status == BookingStatus.pending;
    bool isDeclined(BookingSummary b) =>
        b.status == BookingStatus.rejected ||
        b.status == BookingStatus.expired ||
        b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.noShow;

    int countFor(_HostFilter f) => switch (f) {
          _HostFilter.all => all.length,
          _HostFilter.accepted =>
            all.where((b) => b.status == BookingStatus.accepted).length,
          _HostFilter.confirmed =>
            all.where((b) => b.status == BookingStatus.confirmed).length,
          _HostFilter.checkedOut =>
            all.where((b) => b.status == BookingStatus.completed).length,
          _HostFilter.declined => all.where(isDeclined).length,
        };

    final filtered = all
        .where((b) => switch (_filter) {
              _HostFilter.all => true,
              _HostFilter.accepted => b.status == BookingStatus.accepted,
              _HostFilter.confirmed => b.status == BookingStatus.confirmed,
              _HostFilter.checkedOut => b.status == BookingStatus.completed,
              _HostFilter.declined => isDeclined(b),
            })
        .toList();

    int ts(BookingSummary b) =>
        (b.createdAt ?? DateTime(2000)).millisecondsSinceEpoch;
    int moveIn(BookingSummary b) =>
        (b.moveInDate ?? DateTime(2100)).millisecondsSinceEpoch;
    filtered.sort((a, b) {
      // Needs response first in "All" view
      if (_filter == _HostFilter.all) {
        final ra = isNew(a) ? 0 : 1;
        final rb = isNew(b) ? 0 : 1;
        if (ra != rb) return ra.compareTo(rb);
      }
      return switch (_sort) {
        _GuestSort.newest => ts(b).compareTo(ts(a)),
        _GuestSort.soonestMoveIn => moveIn(a).compareTo(moveIn(b)),
        _GuestSort.highestRent =>
          (b.monthlyRent ?? 0).compareTo(a.monthlyRent ?? 0),
        _GuestSort.lowestRent =>
          (a.monthlyRent ?? 0).compareTo(b.monthlyRent ?? 0),
      };
    });

    final needsResponse = filtered.where(isNew).toList();
    final handled = filtered.where((b) => !isNew(b)).toList();
    final showSections = _filter == _HostFilter.all &&
        needsResponse.isNotEmpty &&
        handled.isNotEmpty;

    return Column(
      children: [
        _FilterBar<_HostFilter>(
          items: const [
            (value: _HostFilter.all, label: 'All'),
            (value: _HostFilter.accepted, label: 'Accepted'),
            (value: _HostFilter.confirmed, label: 'Confirmed'),
            (value: _HostFilter.checkedOut, label: 'Checked out'),
            (value: _HostFilter.declined, label: 'Declined'),
          ],
          selected: _filter,
          countFor: countFor,
          onSelected: (v) => setState(() => _filter = v),
          onSort: () => _showSort(context),
        ),
        Expanded(
          child: showSections
              ? RefreshIndicator(
                  onRefresh: notifier.refresh,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      _SectionLabel(
                          label: 'Needs your response',
                          count: needsResponse.length),
                      const SizedBox(height: 10),
                      for (final b in needsResponse) ...[
                        BookingCard(
                          booking: b,
                          showPayAction: false,
                          isHost: true,
                          callingGuest: _callingGuestIds.contains(b.id),
                          onCallGuest: () => _callGuest(b),
                          messagingGuest: _messagingGuestIds.contains(b.id),
                          onMessageGuest: () => _messageGuest(b),
                          onTap: () =>
                              context.push(AppRoutes.booking(b.id, host: true)),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 8),
                      _SectionLabel(label: 'Handled', count: handled.length),
                      const SizedBox(height: 10),
                      for (final b in handled) ...[
                        BookingCard(
                          booking: b,
                          showPayAction: false,
                          isHost: true,
                          callingGuest: _callingGuestIds.contains(b.id),
                          onCallGuest: () => _callGuest(b),
                          messagingGuest: _messagingGuestIds.contains(b.id),
                          onMessageGuest: () => _messageGuest(b),
                          onTap: () =>
                              context.push(AppRoutes.booking(b.id, host: true)),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                )
              : PagedList<BookingSummary>(
                  state: state.copyWith(items: filtered),
                  onRefresh: notifier.refresh,
                  onLoadMore: notifier.loadMore,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  empty: const EmptyView(
                    icon: Icons.inbox_outlined,
                    title: 'No requests received',
                    message:
                        'Booking requests for your listings will appear here.',
                  ),
                  itemBuilder: (context, b) => BookingCard(
                    booking: b,
                    showPayAction: false,
                    isHost: true,
                    callingGuest: _callingGuestIds.contains(b.id),
                    onCallGuest: () => _callGuest(b),
                    messagingGuest: _messagingGuestIds.contains(b.id),
                    onMessageGuest: () => _messageGuest(b),
                    onTap: () =>
                        context.push(AppRoutes.booking(b.id, host: true)),
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _showSort(BuildContext context) async {
    final p = context.palette;
    final picked = await showModalBottomSheet<_GuestSort>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                title: Text('Sort by',
                    style: Theme.of(ctx).textTheme.titleMedium)),
            for (final e in const [
              (v: _GuestSort.newest, label: 'Newest'),
              (v: _GuestSort.soonestMoveIn, label: 'Soonest move-in'),
              (v: _GuestSort.highestRent, label: 'Highest rent'),
              (v: _GuestSort.lowestRent, label: 'Lowest rent'),
            ])
              ListTile(
                title: Text(e.label),
                trailing: _sort == e.v
                    ? Icon(Icons.check_rounded, color: p.ink)
                    : null,
                onTap: () => Navigator.pop(ctx, e.v),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _sort = picked);
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(label, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: p.surfaceAlt,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.line),
          ),
          child: Text('$count', style: t.bodySmall?.copyWith(color: p.body)),
        ),
      ],
    );
  }
}

class _FilterBar<T> extends StatelessWidget {
  const _FilterBar({
    required this.items,
    required this.selected,
    required this.countFor,
    required this.onSelected,
    required this.onSort,
  });

  final List<({T value, String label})> items;
  final T selected;
  final int Function(T) countFor;
  final ValueChanged<T> onSelected;
  final VoidCallback onSort;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  for (final item in items) ...[
                    _FilterChip(
                      label: item.label,
                      count: countFor(item.value),
                      selected: selected == item.value,
                      onTap: () => onSelected(item.value),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sort',
            onPressed: onSort,
            icon: Icon(Icons.tune_rounded, color: p.ink),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.ink : p.body;
    final text = count > 0 ? '$label · $count' : label;
    return Material(
      color: selected ? p.surfaceAlt : p.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? p.ink.withValues(alpha: 0.35) : p.inputBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
          ),
        ),
      ),
    );
  }
}
