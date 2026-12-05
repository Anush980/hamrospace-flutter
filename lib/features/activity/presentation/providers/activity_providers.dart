import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';

/// "id:status" keys the user has already seen, per account, stored on this device.
class SeenBookingStates extends Notifier<Set<String>> {
  String get _key => 'seen_booking_states_${ref.read(currentUserKeyProvider) ?? 'guest'}';

  @override
  Set<String> build() {
    final key = 'seen_booking_states_${ref.watch(currentUserKeyProvider) ?? 'guest'}';
    return ref.watch(sharedPreferencesProvider).getStringList(key)?.toSet() ?? <String>{};
  }

  Future<void> markSeen(Iterable<String> keys) async {
    final next = {...state, ...keys};
    if (next.length == state.length) return;
    state = next;
    await ref.read(sharedPreferencesProvider).setStringList(_key, next.toList());
  }
}

final seenBookingStatesProvider =
    NotifierProvider<SeenBookingStates, Set<String>>(SeenBookingStates.new);

String activityKey(BookingSummary b) => '${b.id}:${b.status.name}';

/// Booking updates (accepted, cancelled, completed...) that the user hasn't opened yet.
/// Pending requests are not news. Guests never trigger a request.
final unseenActivityKeysProvider = Provider<Set<String>>((ref) {
  final authed = ref.watch(authControllerProvider.select((s) => s.status)) == AuthStatus.authenticated;
  if (!authed) return const {};
  final items = ref.watch(myBookingsProvider.select((s) => s.items));
  final seen = ref.watch(seenBookingStatesProvider);
  return {
    for (final b in items)
      if (b.status != BookingStatus.pending && b.status != BookingStatus.requested && !seen.contains(activityKey(b))) activityKey(b),
  };
});

final unseenActivityCountProvider =
    Provider<int>((ref) => ref.watch(unseenActivityKeysProvider).length);
