import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/activity/presentation/providers/activity_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/guest_gate.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/widgets/booking_card.dart';

/// Bookings tab (and the pushed "/bookings" page): Active vs Past, newest first.
class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  int _tab = 0; // 0 active, 1 past

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) == AuthStatus.authenticated;
    if (!authed) {
      return const GuestGate(
        icon: Icons.event_available_outlined,
        title: 'Bookings',
        message: 'Log in to see your bookings and updates from hosts.',
        from: AppRoutes.bookingsTab,
      );
    }

    final p = context.palette;
    final unseen = ref.watch(unseenActivityCountProvider);
    final state = ref.watch(myBookingsProvider);
    final notifier = ref.read(myBookingsProvider.notifier);

    int ts(BookingSummary b) => (b.createdAt ?? DateTime(2000)).millisecondsSinceEpoch;
    final all = [...state.items]..sort((a, b) => ts(b).compareTo(ts(a)));
    final active = all.where((b) => b.status.isActive).toList();
    final past = all.where((b) => !b.status.isActive).toList();
    final shown = _tab == 0 ? active : past;

    // The tab being viewed may be empty while more pages exist: keep loading.
    if (shown.isEmpty && state.hasNext && !state.loading && !state.loadingMore) {
      Future.microtask(notifier.loadMore);
    }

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
            onPressed: () => context.push(AppRoutes.activity),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                backgroundColor: p.surface,
                foregroundColor: p.ink,
                selectedBackgroundColor: p.primarySoft,
                selectedForegroundColor: p.primarySoftText,
                side: BorderSide(color: p.inputBorder),
              ),
              segments: [
                ButtonSegment(value: 0, label: Text('Active (${active.length})')),
                ButtonSegment(value: 1, label: Text('Past (${past.length})')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
        ),
        Expanded(
          child: PagedList<BookingSummary>(
            state: state.copyWith(items: shown),
            onRefresh: notifier.refresh,
            onLoadMore: notifier.loadMore,
            empty: EmptyView(
              icon: _tab == 0 ? Icons.event_available_outlined : Icons.history_rounded,
              title: _tab == 0 ? 'No active bookings' : 'No past bookings',
              message: _tab == 0 ? 'Places you reserve show up here, with the host\u2019s answer.' : 'Completed and cancelled bookings are kept here.',
            ),
            itemBuilder: (context, b) => BookingCard(booking: b, onTap: () => context.push(AppRoutes.booking(b.id))),
          ),
        ),
      ]),
    );
  }
}
