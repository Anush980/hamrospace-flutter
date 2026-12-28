import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/end_of_list_footer.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_card.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';
import 'package:hamrospace/features/search/presentation/widgets/map_search_view.dart';
import 'package:hamrospace/features/search/presentation/widgets/search_filter_sheet.dart';

enum _Mode { list, map }

/// Search tab: keyword search with filters, or the map. Both share the same filters.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _keyword = TextEditingController();
  final _focus = FocusNode();
  _Mode _mode = _Mode.list;
  bool _mapVisited =
      false; // the map (and its GPS prompt) is only created when first opened

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _keyword.dispose();
    super.dispose();
  }

  void _submit(String v) {
    ref.read(searchFilterProvider.notifier).setKeyword(v);
    final t = v.trim();
    if (t.isNotEmpty) {
      ref.read(searchHistoryProvider.notifier).add(t);
    }
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(searchResetTickProvider, (_, __) {
      _keyword.clear();
      _focus.unfocus();
      ref.read(searchFilterProvider.notifier).reset();
      ref.read(searchSortProvider.notifier).reset();
      ref.read(mapSearchProvider.notifier).reset();
      setState(() {
        _mode = _Mode.list;
        _mapVisited = false;
      });
    });

    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final filter = ref.watch(searchFilterProvider);
    final count = activeFilterCount(filter);
    final results = ref.watch(searchResultsProvider);
    final notifier = ref.read(searchResultsProvider.notifier);

    return Scaffold(
      body: Column(children: [
        if (_mode == _Mode.list)
          Container(
            decoration: BoxDecoration(
                color: p.surface,
                border: Border(bottom: BorderSide(color: p.line))),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(children: [
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _keyword,
                        focusNode: _focus,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _submit,
                        onChanged: (_) => setState(() {}),
                        style: t.bodyLarge?.copyWith(color: p.ink),
                        decoration: InputDecoration(
                          hintText: 'Search area, place or keyword',
                          prefixIcon:
                              Icon(Icons.search_rounded, color: p.muted),
                          suffixIcon: filter.keyword != null || _keyword.text.isNotEmpty
                              ? IconButton(
                                  icon:
                                      Icon(Icons.close_rounded, color: p.muted),
                                  onPressed: () {
                                    _keyword.clear();
                                    _submit('');
                                    setState(() {});
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          border: _pill(p.inputBorder),
                          enabledBorder: _pill(p.inputBorder),
                          focusedBorder: _pill(p.accent, 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Badge(
                      isLabelVisible: count > 0,
                      label: Text('$count'),
                      backgroundColor: p.primary,
                      child: Material(
                        color: p.surface,
                        shape: CircleBorder(
                            side: BorderSide(color: p.inputBorder)),
                        child: IconButton(
                          tooltip: 'Filters',
                          icon: Icon(Icons.tune_rounded, color: p.ink),
                          onPressed: () => SearchFilterSheet.show(context),
                        ),
                      ),
                    ),
                  ]),
                  if (_focus.hasFocus &&
                      _keyword.text.trim().isEmpty &&
                      ref.watch(searchHistoryProvider).isNotEmpty)
                    _SearchHistoryPanel(
                      items: ref.watch(searchHistoryProvider),
                      onSelect: (value) {
                        _keyword.text = value;
                        _keyword.selection = TextSelection.collapsed(
                            offset: value.length);
                        _submit(value);
                      },
                      onRemove: (value) => ref
                          .read(searchHistoryProvider.notifier)
                          .remove(value),
                      onClear: () => ref
                          .read(searchHistoryProvider.notifier)
                          .clear(),
                    ),
                  const SizedBox(height: 10),
                  const _QuickFilters(),
                  if ((filter.minPrice != null || filter.maxPrice != null) ||
                      filter.listingTypeId != null || filter.purpose != null || filter.bookingMode != null ||
                      filter.amenityIds.isNotEmpty ||
                      filter.latitude != null) ...[
                    const SizedBox(height: 10),
                    _ActiveFilters(filter: filter),
                  ],
                ]),
              ),
            ),
          ),
        Expanded(
          child: Stack(children: [
            IndexedStack(
              index: _mode == _Mode.list ? 0 : 1,
              children: [
                PagedList<ListingSummary>(
                  state: results,
                  onRefresh: notifier.refresh,
                  onLoadMore: notifier.loadMore,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                  skeleton: const ListingListSkeleton(),
                  empty: const EmptyView(
                    icon: Icons.search_off_rounded,
                    title: 'No matches',
                    message: 'Try a different keyword or loosen the filters.',
                  ),
                  endFooter: EndOfListFooter(
                    onSearch: () {
                      setState(() => _mode = _Mode.list);
                      _focus.requestFocus();
                    },
                    actionLabel: 'Search again',
                    message: 'Try another keyword or adjust your filters to keep exploring.',
                  ),
                  itemBuilder: (context, l) => ListingCard(
                    listing: l,
                    distanceKm: l.distanceKm,
                    onTap: () => context.push(AppRoutes.listing(l.id)),
                  ),
                ),
                _mapVisited
                    ? MapSearchView(
                        onFilters: () => SearchFilterSheet.show(context),
                        onShowList: () => setState(() => _mode = _Mode.list),
                      )
                    : const SizedBox.shrink(),
              ],
            ),
            if (_mode == _Mode.list)
              Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: Center(
                  child: _MapFab(
                    onTap: () => setState(() {
                      _mode = _Mode.map;
                      _mapVisited = true;
                    }),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }

  OutlineInputBorder _pill(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: c, width: w));
}

/// Compact quick filters/sort row. Small chips so more can be added later.
class _QuickFilters extends ConsumerWidget {
  const _QuickFilters();

  void _togglePrice(WidgetRef ref) {
    final current = ref.read(searchSortProvider);
    // First tap: low to high. Following taps alternate the direction.
    final next = current == SearchSort.priceLowToHigh
        ? SearchSort.priceHighToLow
        : SearchSort.priceLowToHigh;
    ref.read(searchSortProvider.notifier).setSort(next);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(searchSortProvider);
    final filter = ref.watch(searchFilterProvider);
    final verified = filter.verifiedOnly == true;
    final priceIcon = switch (sort) {
      SearchSort.priceLowToHigh => Icons.arrow_upward_rounded,
      SearchSort.priceHighToLow => Icons.arrow_downward_rounded,
      _ => Icons.unfold_more_rounded,
    };
    final priceTip = switch (sort) {
      SearchSort.priceLowToHigh => 'Price: low to high. Tap for high to low.',
      SearchSort.priceHighToLow => 'Price: high to low. Tap for low to high.',
      _ => 'Sort by price, low to high.',
    };

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickChip(
            key: const Key('sort-best'),
            label: 'Best match',
            selected: sort == SearchSort.bestMatch,
            onTap: () => ref
                .read(searchSortProvider.notifier)
                .setSort(SearchSort.bestMatch),
          ),
          const SizedBox(width: 8),
          _QuickChip(
            key: const Key('sort-price'),
            label: 'Price',
            trailingIcon: priceIcon,
            tooltip: priceTip,
            selected: sort.isPrice,
            onTap: () => _togglePrice(ref),
          ),
          const SizedBox(width: 8),
          _QuickChip(
            label: 'Verified',
            selected: verified,
            onTap: () => ref.read(searchFilterProvider.notifier).update(
                filter.copyWith(verifiedOnly: verified ? null : true)),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingIcon,
    this.tooltip,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? trailingIcon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.ink : p.body;
    final chip = Material(
      color: selected ? p.surfaceAlt : p.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? p.ink.withValues(alpha: 0.35) : p.inputBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: 16, color: fg),
            ],
          ]),
        ),
      ),
    );
    if (tooltip == null) return chip;
    return Tooltip(message: tooltip!, child: chip);
  }
}

class _MapFab extends StatelessWidget {
  const _MapFab({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.ink,
      elevation: 5,
      borderRadius: BorderRadius.circular(999),
      shadowColor: Colors.black45,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.map_outlined, size: 18, color: p.canvas),
            const SizedBox(width: 8),
            Text(
              'Map',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: p.canvas,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SearchHistoryPanel extends StatelessWidget {
  const _SearchHistoryPanel({
    required this.items,
    required this.onSelect,
    required this.onRemove,
    required this.onClear,
  });

  final List<String> items;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 0),
            child: Row(children: [
              Text('Recent searches',
                  style: t.labelMedium?.copyWith(color: p.muted)),
              const Spacer(),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Clear all'),
              ),
            ]),
          ),
          for (final item in items)
            ListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: Icon(Icons.history_rounded, color: p.muted, size: 20),
              title: Text(item,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(color: p.ink)),
              trailing: IconButton(
                tooltip: 'Remove',
                icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
                onPressed: () => onRemove(item),
              ),
              onTap: () => onSelect(item),
              contentPadding:
                  const EdgeInsets.only(left: 12, right: 4),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Removable summary chips for the filters that are on.
class _ActiveFilters extends ConsumerWidget {
  const _ActiveFilters({required this.filter});
  final ListingFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(searchFilterProvider.notifier);
    final chips = <({String label, VoidCallback onDeleted})>[
      if (filter.minPrice != null || filter.maxPrice != null)
        (
          label:
              '${filter.minPrice != null ? formatRsShort(filter.minPrice!) : 'Rs 0'} \u2013 ${filter.maxPrice != null ? formatRsShort(filter.maxPrice!) : 'any'}',
          onDeleted: () =>
              ctrl.update(filter.copyWith(minPrice: null, maxPrice: null)),
        ),
      if (filter.propertyType != null)
        (
          label: filter.propertyType!.label,
          onDeleted: () => ctrl.update(filter.copyWith(propertyType: null)),
        ),
      // Verified is toggled from the quick chip row, so don't duplicate it here.

      if (filter.amenityIds.isNotEmpty)
        (
          label: '${filter.amenityIds.length} amenities',
          onDeleted: () => ctrl.update(filter.copyWith(amenityIds: const [])),
        ),
      if (filter.latitude != null)
        (
          label: 'Within ${(filter.radiusKm ?? 5).round()} km',
          onDeleted: () => ctrl.update(
              filter.copyWith(latitude: null, longitude: null, radiusKm: null)),
        ),
    ];
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final p = context.palette;
          return InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: chips[i].onDeleted,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.line),
              ),
              child: Text(
                chips[i].label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 12,
                      color: p.body,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          );
        },
      ),
    );
  }
}
