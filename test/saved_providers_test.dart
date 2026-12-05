import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/mock/mock_store.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/saved/presentation/providers/saved_providers.dart';

void main() {
  setUp(() {
    MockStore.instance.savedListingIds
      ..clear()
      ..add('l1');
  });

  test('saved ids load for the signed-in user and toggle optimistically',
      () async {
    final container = ProviderContainer(
      overrides: [currentUserKeyProvider.overrideWithValue('test@user')],
    );
    addTearDown(container.dispose);
    final sub = container.listen(savedListingsProvider, (_, __) {});
    addTearDown(sub.close);

    for (var i = 0;
        i < 20 && container.read(savedListingsProvider).isEmpty;
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(container.read(savedListingsProvider), ['l1']);

    final failure =
        await container.read(savedListingsProvider.notifier).toggle('l2');

    expect(failure, isNull);
    expect(container.read(savedListingsProvider), ['l2', 'l1']);
    expect(MockStore.instance.savedListingIds, ['l2', 'l1']);
  });
}
