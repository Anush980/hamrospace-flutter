import 'package:flutter/material.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/widgets/state_views.dart';

/// Infinite-scroll list with pull-to-refresh and loading / error / empty states.
class PagedList<T> extends StatelessWidget {
  const PagedList({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.itemBuilder,
    required this.empty,
    this.skeleton,
    this.endFooter,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 24),
    this.spacing = 14,
  });

  final PagedState<T> state;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget empty;
  final Widget? skeleton;
  final Widget? endFooter;
  final EdgeInsets padding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (state.loading && state.items.isEmpty) {
      return skeleton ?? const LoadingView();
    }
    if (state.failure != null && state.items.isEmpty) {
      return ErrorView(failure: state.failure!, onRetry: onRefresh);
    }
    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: LayoutBuilder(
          builder: (context, c) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [SizedBox(height: c.maxHeight, child: empty)],
          ),
        ),
      );
    }

    final showEndFooter = endFooter != null &&
        !state.hasNext &&
        !state.loadingMore &&
        state.failure == null &&
        state.items.isNotEmpty;
    final hasFooter =
        state.loadingMore || (state.failure != null) || showEndFooter;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.pixels >= n.metrics.maxScrollExtent - 320) onLoadMore();
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: state.items.length + (hasFooter ? 1 : 0),
          separatorBuilder: (_, __) => SizedBox(height: spacing),
          itemBuilder: (context, i) {
            if (i < state.items.length) return itemBuilder(context, state.items[i]);
            if (state.loadingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (state.failure != null) {
              return Center(
                child: TextButton(onPressed: onLoadMore, child: const Text('Couldn\u2019t load more. Retry')),
              );
            }
            return endFooter ?? const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
