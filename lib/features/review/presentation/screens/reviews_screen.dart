import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/review/presentation/providers/review_providers.dart';
import 'package:hamrospace/features/review/presentation/widgets/review_card.dart';

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key, required this.listingId});
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(listingReviewsProvider(listingId));
    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          failure: e is Failure ? e : const Failure(type: FailureType.unknown, message: 'Could not load reviews.'),
          onRetry: () => ref.invalidate(listingReviewsProvider(listingId)),
        ),
        data: (reviews) => reviews.isEmpty
            ? const EmptyView(icon: Icons.rate_review_outlined, title: 'No reviews yet')
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(listingReviewsProvider(listingId).future),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  itemCount: reviews.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => ReviewCard(review: reviews[i]),
                ),
              ),
      ),
    );
  }
}
