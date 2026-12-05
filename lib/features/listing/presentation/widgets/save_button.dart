import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/saved/presentation/providers/saved_providers.dart';

/// Bookmark on a photo: outline when unsaved, filled when saved. Both stay
/// white so the icon matches the other photo overlay actions.
class SaveButton extends ConsumerWidget {
  const SaveButton({super.key, required this.listingId});
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedListingsProvider).contains(listingId);
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;

    return IconButton(
      tooltip: saved ? 'Remove from saved' : 'Save',
      onPressed: () async {
        if (!authed) {
          final from = GoRouterState.of(context).uri.toString();
          context.push(AppRoutes.loginWith(from));
          return;
        }
        final failure =
            await ref.read(savedListingsProvider.notifier).toggle(listingId);
        if (failure != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failure.displayMessage)),
          );
        }
      },
      icon: Icon(
        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: context.palette.bookmark,
        size: 28,
        shadows: const [Shadow(color: Color(0x99000000), blurRadius: 8)],
      ),
    );
  }
}
