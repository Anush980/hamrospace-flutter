import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/widgets/booking_card.dart';

/// Host: booking requests for my listings (`GET /v1/bookings/requests`). Requests that need an
/// answer come first.
class HostRequestsScreen extends ConsumerWidget {
  const HostRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(incomingRequestsProvider);
    final notifier = ref.read(incomingRequestsProvider.notifier);

    int rank(BookingSummary b) => (b.status == BookingStatus.requested || b.status == BookingStatus.pending) ? 0 : 1;
    int ts(BookingSummary b) => (b.createdAt ?? DateTime(2000)).millisecondsSinceEpoch;
    final items = [...state.items]..sort((a, b) => rank(a) != rank(b) ? rank(a).compareTo(rank(b)) : ts(b).compareTo(ts(a)));

    return Scaffold(
      appBar: AppBar(title: const Text('Booking requests')),
      body: PagedList<BookingSummary>(
        state: state.copyWith(items: items),
        onRefresh: notifier.refresh,
        onLoadMore: notifier.loadMore,
        empty: const EmptyView(
          icon: Icons.inbox_outlined,
          title: 'No booking requests yet',
          message: 'When someone requests one of your places, it will show up here.',
        ),
        itemBuilder: (context, b) => BookingCard(
          booking: b,
          onTap: () => context.push(AppRoutes.booking(b.id, host: true)),
        ),
      ),
    );
  }
}
