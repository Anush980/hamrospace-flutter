import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/guest_gate.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';

class HostScreen extends ConsumerStatefulWidget {
  const HostScreen({super.key});

  @override
  ConsumerState<HostScreen> createState() => _HostScreenState();
}

class _HostScreenState extends ConsumerState<HostScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
    if (!authed) {
      return const GuestGate(
        icon: Icons.home_work_outlined,
        title: 'My listings',
        message: 'Log in to list your place and manage your listings.',
        from: AppRoutes.host,
      );
    }

    final state = ref.watch(myListingsProvider);
    final notifier = ref.read(myListingsProvider.notifier);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? state.items
        : state.items.where((l) {
            return l.title.toLowerCase().contains(q) ||
                l.address.toLowerCase().contains(q) ||
                (l.area ?? '').toLowerCase().contains(q) ||
                l.propertyType.label.toLowerCase().contains(q) ||
                l.roomType.label.toLowerCase().contains(q);
          }).toList();
    final count = filtered.length;

    return Scaffold(
      appBar: AppBar(title: const Text('My listings')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search your listings...',
                prefixIcon: Icon(Icons.search_rounded, color: p.muted),
                suffixIcon: q.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear',
                        icon: Icon(Icons.close_rounded, color: p.muted),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: p.surfaceAlt,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  borderSide: BorderSide(color: p.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  borderSide: BorderSide(color: p.line),
                ),
              ),
            ),
          ),
          if (!state.loading || state.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('$count ${count == 1 ? 'listing' : 'listings'}',
                  style: t.bodySmall?.copyWith(color: p.muted)),
            ),
          Expanded(
            child: PagedList<ListingSummary>(
              state: state.copyWith(items: filtered),
              onRefresh: notifier.refresh,
              onLoadMore: q.isEmpty ? notifier.loadMore : () async {},
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              skeleton: const _HostSkeleton(),
              empty: EmptyView(
                icon: Icons.home_work_outlined,
                title: q.isNotEmpty ? 'No matching listings' : 'No listings yet',
                message: q.isNotEmpty
                    ? 'Try a different keyword.'
                    : 'Add your first place to start hosting.',
              ),
              itemBuilder: (context, l) => _HostCard(
                listing: l,
                onTap: () => context.push(AppRoutes.listing(l.id)),
                onEdit: () => context.push(AppRoutes.listingEdit(l.id)),
                onDelete: () => _confirmDelete(context, ref, l),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: AppButton(
                label: 'Add listing',
                onPressed: () => context.push(AppRoutes.newListing),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, ListingSummary l) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text('“${l.title}” will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final result = await ref.read(deleteListingProvider)(l.id);
    if (!context.mounted) return;
    switch (result) {
      case Success():
        ref.read(myListingsProvider.notifier).refresh();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Listing deleted.')));
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.displayMessage)));
    }
  }
}

class _HostCard extends StatelessWidget {
  const _HostCard({
    required this.listing,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });
  final ListingSummary listing;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final imageUrl = listing.coverImageUrl == null ? null : resolveMediaUrl(listing.coverImageUrl!);
    final area = (listing.area != null && listing.area!.trim().isNotEmpty)
        ? listing.area!.trim()
        : listing.address;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 92,
                    height: 92,
                    child: imageUrl == null
                        ? Container(
                            color: p.surfaceAlt,
                            alignment: Alignment.center,
                            child: Icon(Icons.image_outlined, color: p.muted),
                          )
                        : CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: p.surfaceAlt),
                            errorWidget: (_, __, ___) => Container(
                              color: p.surfaceAlt,
                              alignment: Alignment.center,
                              child: Icon(Icons.image_outlined, color: p.muted),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(listing.title,
                          style: t.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(area,
                          style: t.bodySmall?.copyWith(color: p.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      Text('${listing.propertyType.label} · ${listing.roomType.label}',
                          style: t.bodySmall?.copyWith(color: p.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Text('${formatRs(listing.rent)} ${listing.pricingType.unit}',
                          style: t.titleSmall),
                    ],
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: PopupMenuButton<String>(
                    tooltip: 'More options',
                    icon: Icon(Icons.more_horiz_rounded, color: p.ink),
                    onSelected: (v) {
                      if (v == 'edit') onEdit();
                      if (v == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HostSkeleton extends StatelessWidget {
  const _HostSkeleton();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget box({double? w, double h = 12, double r = 6}) => Container(
          width: w, height: h,
          decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(r)));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: 4,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.line)),
        child: Row(children: [
          Container(width: 92, height: 92, decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            box(w: 160, h: 14), const SizedBox(height: 8), box(w: 100), const SizedBox(height: 8), box(w: 120), const SizedBox(height: 10), box(w: 90, h: 14),
          ])),
        ]),
      ),
    );
  }
}
