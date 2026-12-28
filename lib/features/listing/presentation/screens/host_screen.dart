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
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/guest_gate.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';

enum _HostStatusFilter { all, active, inactive, unavailable }

class HostScreen extends ConsumerStatefulWidget {
  const HostScreen({super.key});

  @override
  ConsumerState<HostScreen> createState() => _HostScreenState();
}

class _HostScreenState extends ConsumerState<HostScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  _HostStatusFilter _status = _HostStatusFilter.all;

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
    final activeCount = state.items.where((l) => l.active).length;
    final inactiveCount = state.items.length - activeCount;
    final unavailableCount = state.items.where((l) => !l.available).length;
    final statusFiltered = switch (_status) {
      _HostStatusFilter.all => state.items,
      _HostStatusFilter.active => state.items.where((l) => l.active).toList(),
      _HostStatusFilter.inactive => state.items.where((l) => !l.active).toList(),
      _HostStatusFilter.unavailable =>
        state.items.where((l) => !l.available).toList(),
    };
    final filtered = q.isEmpty
        ? statusFiltered
        : statusFiltered.where((l) {
            return l.title.toLowerCase().contains(q) ||
                l.address.toLowerCase().contains(q) ||
                (l.area ?? '').toLowerCase().contains(q) ||
                l.typeLabel.toLowerCase().contains(q) ||
                (l.listingType?.code.toLowerCase().contains(q) ?? false);
          }).toList();
    final count = filtered.length;

    String filterLabel(_HostStatusFilter f) => switch (f) {
          _HostStatusFilter.all => 'All (${state.items.length})',
          _HostStatusFilter.active => 'Active ($activeCount)',
          _HostStatusFilter.inactive => 'Inactive ($inactiveCount)',
          _HostStatusFilter.unavailable => 'Unavailable ($unavailableCount)',
        };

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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in _HostStatusFilter.values) ...[
                    FilterPill(
                      label: filterLabel(f),
                      selected: _status == f,
                      onTap: () => setState(() => _status = f),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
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
              onLoadMore:
                  q.isEmpty && _status == _HostStatusFilter.all ? notifier.loadMore : () async {},
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              skeleton: const _HostSkeleton(),
              empty: EmptyView(
                icon: Icons.home_work_outlined,
                title: q.isNotEmpty
                    ? 'No matching listings'
                    : _status == _HostStatusFilter.all
                        ? 'No listings yet'
                        : 'No ${_status.name} listings',
                message: q.isNotEmpty
                    ? 'Try a different keyword.'
                    : _status == _HostStatusFilter.all
                        ? 'Add your first place to start hosting.'
                        : 'Try a different filter.',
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

class _HostCard extends ConsumerStatefulWidget {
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
  ConsumerState<_HostCard> createState() => _HostCardState();
}

class _HostCardState extends ConsumerState<_HostCard> {
  bool _busy = false;

  Future<bool> _confirm(
    String title,
    String message,
    String confirmLabel, {
    bool destructive = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: context.palette.error)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _toggleActive() async {
    if (_busy) return;
    final activating = !widget.listing.active;
    final ok = await _confirm(
      activating ? 'Resume listing?' : 'Pause listing?',
      activating
          ? 'Your listing will appear in public search again.'
          : 'Your listing will be hidden from public search. You can resume it anytime.',
      activating ? 'Resume' : 'Pause',
      destructive: !activating,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final result =
        await ref.read(toggleListingActiveProvider)(widget.listing.id);
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (_) {
        ref.invalidate(myListingsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(activating
                  ? 'Listing resumed.'
                  : 'Listing paused.')),
        );
      },
    );
  }

  Future<void> _toggleAvailable() async {
    if (_busy) return;
    final available = !widget.listing.available;
    final ok = await _confirm(
      available ? 'Mark available?' : 'Mark unavailable?',
      available
          ? 'Guests will be able to book this listing again.'
          : 'Guests will no longer see this listing as available. You can change it back anytime.',
      available ? 'Mark available' : 'Mark unavailable',
      destructive: !available,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(updateListingProvider)(
      widget.listing.id,
      ListingUpdateParams(available: available),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (_) {
        ref.invalidate(myListingsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(available
                ? 'Listing marked available.'
                : 'Listing marked unavailable.'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final listing = widget.listing;
    final imageUrl = listing.coverImageUrl == null
        ? null
        : resolveMediaUrl(listing.coverImageUrl!);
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
          onTap: widget.onTap,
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
                      Text('${listing.typeLabel} · ${listing.isForSale ? 'For sale' : 'For rent'}',
                          style: t.bodySmall?.copyWith(color: p.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                              '${formatRs(listing.rent)} ${listing.pricingType.unit}',
                              style: t.titleSmall),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: listing.active
                                  ? p.verifiedBg
                                  : p.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              listing.active ? 'Active' : 'Inactive',
                              style: t.labelSmall?.copyWith(
                                fontSize: 10,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w700,
                                color:
                                    listing.active ? p.verified : p.muted,
                              ),
                            ),
                          ),
                          if (!listing.available)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: p.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Unavailable',
                                style: t.labelSmall?.copyWith(
                                  fontSize: 10,
                                  letterSpacing: 0,
                                  fontWeight: FontWeight.w700,
                                  color: p.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: PopupMenuButton<String>(
                    tooltip: 'More options',
                    enabled: !_busy,
                    icon: _busy
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.muted,
                            ),
                          )
                        : Icon(Icons.more_horiz_rounded, color: p.ink),
                    onSelected: (v) {
                      if (v == 'edit') widget.onEdit();
                      if (v == 'pause') _toggleActive();
                      if (v == 'availability') _toggleAvailable();
                      if (v == 'delete') widget.onDelete();
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'pause',
                        child: Text(listing.active
                            ? 'Pause listing'
                            : 'Resume listing'),
                      ),
                      PopupMenuItem(
                        value: 'availability',
                        child: Text(listing.available
                            ? 'Mark unavailable'
                            : 'Mark available'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete',
                            style: TextStyle(color: p.error)),
                      ),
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
