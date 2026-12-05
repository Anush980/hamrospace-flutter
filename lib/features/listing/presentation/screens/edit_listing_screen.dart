import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/add_listing_screen.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_owner.dart';

/// Loads an existing listing and opens the shared wizard in edit mode.
class EditListingScreen extends ConsumerWidget {
  const EditListingScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(listingDetailProvider(id));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Edit listing')),
        body: const LoadingView(),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Edit listing')),
        body: ErrorView(
          failure: e is Failure
              ? e
              : const Failure(type: FailureType.unknown, message: 'Could not load this listing.'),
          onRetry: () => ref.invalidate(listingDetailProvider(id)),
        ),
      ),
      data: (listing) {
        final isOwner = isListingOwner(
          listing,
          ref.watch(authControllerProvider.select((s) => s.user?.email)),
        );
        if (!isOwner) {
          return Scaffold(
            appBar: AppBar(title: const Text('Edit listing')),
            body: const EmptyView(
              icon: Icons.lock_outline_rounded,
              title: 'Not your listing',
              message: 'You can only edit listings that you host.',
            ),
          );
        }
        return AddListingScreen(initial: listing);
      },
    );
  }
}
