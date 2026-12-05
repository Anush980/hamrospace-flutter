import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/mock/mock_store.dart';
import 'package:hamrospace/core/pagination/page_result.dart';

void main() {
  setUp(() => MockStore.instance.savedListingIds.clear());

  test('mock saved repository stores listings newest first', () async {
    final repository = MockSavedRepository();

    expect(
      (await repository.getSavedIds()).fold((_) => null, (ids) => ids),
      isEmpty,
    );

    await repository.add('l1');
    await repository.add('l2');

    expect(
      (await repository.getSavedIds()).fold((_) => null, (ids) => ids),
      ['l2', 'l1'],
    );

    final page = (await repository.getSaved(const PageRequest(size: 10)))
        .fold((_) => null, (p) => p);
    expect(page, isNotNull);
    expect(page!.items.map((l) => l.id), ['l2', 'l1']);
  });

  test('removing a saved listing drops it from the page', () async {
    final repository = MockSavedRepository();
    await repository.add('l1');

    await repository.remove('l1');

    final page = (await repository.getSaved(const PageRequest(size: 10)))
        .fold((_) => null, (p) => p);
    expect(page!.items, isEmpty);
  });

  test('an unknown listing cannot be saved', () async {
    final repository = MockSavedRepository();

    final result = await repository.add('missing');

    expect(result.fold((failure) => failure.message, (_) => null),
        'Listing not found');
  });
}
