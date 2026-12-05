import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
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
  _Mode _mode = _Mode.list;
  bool _mapVisited =
      false; // the map (and its GPS prompt) is only created when first opened

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  void _submit(String v) =>
      ref.read(searchFilterProvider.notifier).setKeyword(v);

  @override
  Widget build(BuildContext context) {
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(children: [
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _keyword,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _submit,
                        style: t.bodyLarge?.copyWith(color: p.ink),
                        decoration: InputDecoration(
                          hintText: 'Search area, place or keyword',
                          prefixIcon:
                              Icon(Icons.search_rounded, color: p.muted),
                          suffixIcon: filter.keyword != null
                              ? IconButton(
                                  icon:
                                      Icon(Icons.close_rounded, color: p.muted),
                                  onPressed: () {
                                    _keyword.clear();
                                    _submit('');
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
                          onPressed: () => SearchFilterSheet.show(context,
                              showDistance: true),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<_Mode>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        backgroundColor: p.surface,
                        foregroundColor: p.ink,
                        selectedBackgroundColor: p.primarySoft,
                        selectedForegroundColor: p.primarySoftText,
                        side: BorderSide(color: p.inputBorder),
                      ),
                      segments: const [
                        ButtonSegment(
                            value: _Mode.list,
                            icon: Icon(Icons.view_agenda_outlined, size: 18),
                            label: Text('Search')),
                        ButtonSegment(
                            value: _Mode.map,
                            icon: Icon(Icons.map_outlined, size: 18),
                            label: Text('Map')),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (s) => setState(() {
                        _mode = s.first;
                        if (_mode == _Mode.map) _mapVisited = true;
                      }),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _SortBar(),
                  if (count > 0) ...[
                    const SizedBox(height: 10),
                    _ActiveFilters(filter: filter),
                  ],
                ]),
              ),
            ),
          ),
        Expanded(
          child: IndexedStack(
            index: _mode == _Mode.list ? 0 : 1,
            children: [
              PagedList<ListingSummary>(
                state: results,
                onRefresh: notifier.refresh,
                onLoadMore: notifier.loadMore,
                skeleton: const ListingListSkeleton(),
                empty: const EmptyView(
                  icon: Icons.search_off_rounded,
                  title: 'No matches',
                  message: 'Try a different keyword or loosen the filters.',
                ),
                itemBuilder: (context, l) => ListingCard(
                  listing: l,
                  distanceKm: l.distanceKm,
                  onTap: () => context.push(AppRoutes.listing(l.id)),
                ),
              ),
              _mapVisited
                  ? MapSearchView(
                      onFilters: () =>
                          SearchFilterSheet.show(context, showDistance: false),
                      onShowList: () => setState(() => _mode = _Mode.list),
                    )
                  : const SizedBox.shrink(),
            ],
          ),
        ),
      ]),
    );
  }

  OutlineInputBorder _pill(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: c, width: w));
}

/// Compact ranking controls directly under the Search / Map switch.
class _SortBar extends ConsumerWidget {
  const _SortBar();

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
    final priceIcon = switch (sort) {
      SearchSort.priceLowToHigh => Icons.arrow_upward_rounded,
      SearchSort.priceHighToLow => Icons.arrow_downward_rounded,
      _ => Icons.swap_vert_rounded,
    };
    final priceTip = switch (sort) {
      SearchSort.priceLowToHigh => 'Price: low to high. Tap for high to low.',
      SearchSort.priceHighToLow => 'Price: high to low. Tap for low to high.',
      _ => 'Sort by price, low to high.',
    };

    return Row(children: [
      Expanded(
        child: _SortButton(
          key: const Key('sort-best'),
          label: 'Best match',
          icon: Icons.auto_awesome_rounded,
          selected: sort == SearchSort.bestMatch,
          onTap: () => ref
              .read(searchSortProvider.notifier)
              .setSort(SearchSort.bestMatch),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _SortButton(
          key: const Key('sort-price'),
          label: 'Price',
          icon: priceIcon,
          tooltip: priceTip,
          selected: sort.isPrice,
          onTap: () => _togglePrice(ref),
        ),
      ),
    ]);
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.primarySoftText : p.ink;
    final button = Material(
      color: selected ? p.primarySoft : p.surface,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? p.accent : p.inputBorder),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontSize: 13, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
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
      if (filter.verifiedOnly == true)
        (
          label: 'Verified',
          onDeleted: () => ctrl.update(filter.copyWith(verifiedOnly: null)),
        ),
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
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => InputChip(
          label: Text(chips[i].label),
          onDeleted: chips[i].onDeleted,
          visualDensity: VisualDensity.compact,
          backgroundColor: context.palette.primarySoft,
          labelStyle: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(fontSize: 12, color: context.palette.primarySoftText),
          side: BorderSide.none,
          deleteIconColor: context.palette.primarySoftText,
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
