import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';

class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.nextPage = 0,
    this.hasNext = false,
    this.loading = false,
    this.loadingMore = false,
    this.failure,
  });

  final List<T> items;
  final int nextPage;
  final bool hasNext;

  /// First page / refresh in flight.
  final bool loading;
  final bool loadingMore;
  final Failure? failure;

  bool get isEmpty => items.isEmpty;

  PagedState<T> copyWith({
    List<T>? items,
    int? nextPage,
    bool? hasNext,
    bool? loading,
    bool? loadingMore,
    Failure? failure,
    bool clearFailure = false,
  }) =>
      PagedState<T>(
        items: items ?? this.items,
        nextPage: nextPage ?? this.nextPage,
        hasNext: hasNext ?? this.hasNext,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        failure: clearFailure ? null : (failure ?? this.failure),
      );
}

/// Reusable infinite-scroll controller. Subclasses only implement [fetchPage].
/// If the subclass `ref.watch`es something in [build]-time, call
/// `super.build()` to get a fresh load whenever that changes.
abstract class PagedNotifier<T> extends Notifier<PagedState<T>> {
  int _generation = 0;

  Future<Result<PageResult<T>>> fetchPage(int page);

  @override
  PagedState<T> build() {
    Future.microtask(refresh);
    return const PagedState();
  }

  Future<void> refresh() async {
    final gen = ++_generation;
    state = state.copyWith(loading: true, loadingMore: false, clearFailure: true);
    final result = await fetchPage(0);
    if (gen != _generation) return; // a newer refresh superseded this one
    state = result.fold(
      (f) => PagedState<T>(failure: f),
      (p) => PagedState<T>(items: p.items, nextPage: p.page + 1, hasNext: p.hasNext),
    );
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasNext) return;
    final gen = _generation;
    state = state.copyWith(loadingMore: true, clearFailure: true);
    final result = await fetchPage(state.nextPage);
    if (gen != _generation) return;
    state = result.fold(
      (f) => state.copyWith(loadingMore: false, failure: f),
      (p) => state.copyWith(
        items: [...state.items, ...p.items],
        nextPage: p.page + 1,
        hasNext: p.hasNext,
        loadingMore: false,
      ),
    );
  }
}
