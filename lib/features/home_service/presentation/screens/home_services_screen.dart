import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';

const _whatsappGreen = Color(0xFF22A263);

class HomeServicesScreen extends ConsumerStatefulWidget {
  const HomeServicesScreen(
      {super.key, this.initialCategoryId, this.initialCategoryName});
  final String? initialCategoryId;
  final String? initialCategoryName;

  @override
  ConsumerState<HomeServicesScreen> createState() => _HomeServicesScreenState();
}

class _HomeServicesScreenState extends ConsumerState<HomeServicesScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();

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
    _search.dispose();
    super.dispose();
  }

  void _submitSearch(String v) {
    final t = v.trim();
    final filter =
        ref.read(homeServiceFilterProvider(widget.initialCategoryId));
    ref
        .read(homeServiceFilterProvider(widget.initialCategoryId).notifier)
        .state = HomeServiceFilter(
      categoryId: filter.categoryId,
      q: t,
      radiusKm: filter.radiusKm,
      sort: filter.sort,
    );
    if (t.isNotEmpty) {
      ref.read(homeServiceSearchHistoryProvider.notifier).add(t);
    }
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(serviceCategoriesProvider);
    final filter =
        ref.watch(homeServiceFilterProvider(widget.initialCategoryId));
    final providersAsync =
        ref.watch(homeServicesProvider(widget.initialCategoryId));
    final history = ref.watch(homeServiceSearchHistoryProvider);
    final showHistory =
        _focus.hasFocus && history.isNotEmpty && _search.text.trim().isEmpty;

    return Scaffold(
      backgroundColor: context.palette.canvas,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'homeServicesOffer',
        onPressed: () async {
          ref.read(editingHomeServiceProvider.notifier).state = null;
          await context.push(AppRoutes.submitHomeService);
          ref.invalidate(homeServicesProvider(widget.initialCategoryId));
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Offer service'),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: context.palette.ink,
          backgroundColor: context.palette.surface,
          onRefresh: () async {
            ref.invalidate(serviceCategoriesProvider);
            ref.invalidate(homeServicesProvider(widget.initialCategoryId));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
            children: [
              _TopBar(
                onBack: () => context.pop(),
                onMyServices: () => context.push(AppRoutes.myHomeServices),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _SearchField(
                      controller: _search,
                      focusNode: _focus,
                      onChanged: (v) {
                        setState(() {});
                        ref
                            .read(homeServiceFilterProvider(
                                    widget.initialCategoryId)
                                .notifier)
                            .state = HomeServiceFilter(
                          categoryId: filter.categoryId,
                          q: v,
                          radiusKm: filter.radiusKm,
                          sort: filter.sort,
                        );
                      },
                      onSubmitted: _submitSearch,
                      onClear: () {
                        _search.clear();
                        _submitSearch('');
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  _FilterButton(
                    active: filter.radiusKm != null,
                    tooltip: 'Filter distance',
                    onTap: () => _showRadiusFilter(context, ref, filter),
                  ),
                ],
              ),
              if (showHistory)
                _RecentSearches(
                  items: history,
                  onSelect: (value) {
                    _search.text = value;
                    _search.selection =
                        TextSelection.collapsed(offset: value.length);
                    _submitSearch(value);
                    setState(() {});
                  },
                  onRemove: (value) => ref
                      .read(homeServiceSearchHistoryProvider.notifier)
                      .remove(value),
                  onClear: () => ref
                      .read(homeServiceSearchHistoryProvider.notifier)
                      .clear(),
                ),
              const SizedBox(height: 14),
              categoriesAsync.when(
                data: (cats) {
                  const preferred = [
                    'Electrician',
                    'Mover',
                    'Plumber',
                    'Cleaner'
                  ];
                  final byName = {
                    for (final c in cats) c.name.toLowerCase(): c
                  };
                  final ordered = <ServiceCategory>[];
                  for (final name in preferred) {
                    final c = byName.remove(name.toLowerCase());
                    if (c != null) ordered.add(c);
                  }
                  // Keep any other categories (except carpenter) after preferred.
                  for (final c in cats) {
                    if (c.name.toLowerCase() == 'carpenter') continue;
                    if (ordered.any((o) => o.id == c.id)) continue;
                    if (preferred
                        .any((p) => p.toLowerCase() == c.name.toLowerCase())) {
                      continue;
                    }
                    ordered.add(c);
                  }
                  return SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _Chip(
                          label: 'All',
                          selected: filter.categoryId == null,
                          onTap: () => ref
                              .read(homeServiceFilterProvider(
                                      widget.initialCategoryId)
                                  .notifier)
                              .state = HomeServiceFilter(
                            categoryId: null,
                            q: filter.q,
                            radiusKm: filter.radiusKm,
                            sort: filter.sort,
                          ),
                        ),
                        for (final c in ordered)
                          _Chip(
                            label: c.name,
                            selected: filter.categoryId == c.id,
                            onTap: () => ref
                                .read(homeServiceFilterProvider(
                                        widget.initialCategoryId)
                                    .notifier)
                                .state = HomeServiceFilter(
                              categoryId: c.id,
                              q: filter.q,
                              radiusKm: filter.radiusKm,
                              sort: filter.sort,
                            ),
                          ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox(height: 44),
                error: (_, __) => const SizedBox(height: 44),
              ),
              const SizedBox(height: 14),
              _SortChips(
                selected: filter.sort,
                radiusKm: filter.radiusKm,
                onSortChanged: (sort) {
                  ref
                      .read(homeServiceFilterProvider(widget.initialCategoryId)
                          .notifier)
                      .state = HomeServiceFilter(
                    categoryId: filter.categoryId,
                    q: filter.q,
                    radiusKm: filter.radiusKm,
                    sort: sort,
                  );
                },
                onDistanceTap: () => _showRadiusFilter(context, ref, filter),
              ),
              const SizedBox(height: 16),
              providersAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: _EmptyState(),
                    );
                  }
                  return Column(
                    children: [
                      for (final item in items) _ProviderCard(item: item),
                    ],
                  );
                },
                loading: () => const _SkeletonList(),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: ErrorView(
                    failure: e is Failure
                        ? e
                        : Failure(
                            type: FailureType.unknown, message: e.toString()),
                    onRetry: () => ref.invalidate(
                        homeServicesProvider(widget.initialCategoryId)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRadiusFilter(
    BuildContext context,
    WidgetRef ref,
    HomeServiceFilter filter,
  ) async {
    const anySentinel = -1.0;
    final picked = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: context.palette.surface,
      showDragHandle: true,
      builder: (ctx) {
        Widget opt(String label, double value) {
          final selected = (filter.radiusKm ?? anySentinel) == value;
          return ListTile(
            title: Text(label, style: TextStyle(color: context.palette.ink)),
            subtitle: value == anySentinel
                ? Text(
                    'Search all providers without distance limit',
                    style: TextStyle(color: context.palette.muted),
                  )
                : null,
            trailing: selected
                ? Icon(Icons.check_rounded, color: context.palette.ink)
                : null,
            onTap: () => Navigator.pop(ctx, value),
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Distance filter',
                  style: TextStyle(
                    color: context.palette.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              opt('Within 10 km', 10),
              opt('Within 25 km', 25),
              opt('Within 50 km', 50),
              opt('Any distance (no location barrier)', anySentinel),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (picked == null) return;
    final radius = picked == anySentinel ? null : picked;
    ref
        .read(homeServiceFilterProvider(widget.initialCategoryId).notifier)
        .state = HomeServiceFilter(
      categoryId: filter.categoryId,
      q: filter.q,
      radiusKm: radius,
      sort: filter.sort,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onBack,
    required this.onMyServices,
  });
  final VoidCallback onBack;
  final VoidCallback onMyServices;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            tooltip: 'Go back',
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_rounded,
                color: context.palette.ink, size: 22),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Home services',
            style: t.titleLarge?.copyWith(
                color: context.palette.ink, fontWeight: FontWeight.w700),
          ),
        ),
        TextButton(
          onPressed: onMyServices,
          style: TextButton.styleFrom(
            foregroundColor: context.palette.muted,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          child: const Text('My services'),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: TextStyle(color: context.palette.ink, fontSize: 15),
      decoration: InputDecoration(
        hintText: 'Search plumbers, cleaners…',
        hintStyle: TextStyle(color: context.palette.muted),
        prefixIcon: Icon(Icons.search_rounded, color: context.palette.muted),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: Icon(Icons.close_rounded, color: context.palette.muted),
              )
            : null,
        filled: true,
        fillColor: context.palette.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.palette.muted),
        ),
      ),
    );
  }
}

class _RecentSearches extends StatelessWidget {
  const _RecentSearches({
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
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 0),
            child: Row(children: [
              Text('Recent searches',
                  style: t.labelMedium?.copyWith(color: context.palette.muted)),
              const Spacer(),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  foregroundColor: context.palette.muted,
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
              leading: Icon(Icons.history_rounded,
                  color: context.palette.muted, size: 20),
              title: Text(item,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.palette.ink)),
              trailing: IconButton(
                tooltip: 'Remove',
                icon: Icon(Icons.close_rounded,
                    size: 18, color: context.palette.muted),
                onPressed: () => onRemove(item),
              ),
              onTap: () => onSelect(item),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.active,
    required this.tooltip,
    required this.onTap,
  });
  final bool active;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Distance filter',
      child: Material(
        color: active ? context.palette.ink : context.palette.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: active ? context.palette.ink : context.palette.line),
            ),
            child: Icon(
              Icons.tune_rounded,
              color: active ? context.palette.canvas : context.palette.ink,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label category',
        child: Material(
          color: selected ? context.palette.ink : context.palette.surfaceAlt,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  color:
                      selected ? context.palette.canvas : context.palette.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SortChips extends StatelessWidget {
  const _SortChips({
    required this.selected,
    required this.radiusKm,
    required this.onSortChanged,
    required this.onDistanceTap,
  });
  final String selected;
  final double? radiusKm;
  final ValueChanged<String> onSortChanged;
  final VoidCallback onDistanceTap;

  @override
  Widget build(BuildContext context) {
    final isPrice = selected == 'price_asc' || selected == 'price_desc';
    final priceIcon = switch (selected) {
      'price_asc' => Icons.arrow_upward_rounded,
      'price_desc' => Icons.arrow_downward_rounded,
      _ => Icons.unfold_more_rounded,
    };
    final distanceLabel = radiusKm == null
        ? 'Any distance'
        : 'Within ${radiusKm!.toStringAsFixed(0)} km';

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickChip(
            label: 'Nearest',
            selected: selected == 'nearest',
            onTap: () => onSortChanged('nearest'),
            tooltip: 'Sort by nearest',
          ),
          const SizedBox(width: 8),
          _QuickChip(
            label: 'Price',
            selected: isPrice,
            trailingIcon: priceIcon,
            onTap: () {
              // Same toggle behavior as search: low->high then high->low.
              final next = selected == 'price_asc' ? 'price_desc' : 'price_asc';
              onSortChanged(next);
            },
            tooltip: selected == 'price_asc'
                ? 'Price: low to high. Tap for high to low.'
                : selected == 'price_desc'
                    ? 'Price: high to low. Tap for low to high.'
                    : 'Sort by price',
          ),
          const SizedBox(width: 8),
          _QuickChip(
            label: distanceLabel,
            selected: radiusKm != null,
            trailingIcon: Icons.keyboard_arrow_down_rounded,
            onTap: onDistanceTap,
            tooltip: 'Change distance filter',
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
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
    final fg = selected ? context.palette.ink : context.palette.muted;
    final chip = Material(
      color: selected ? context.palette.surfaceAlt : context.palette.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? context.palette.ink.withValues(alpha: 0.35)
              : context.palette.line,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 16, color: fg),
              ],
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: tooltip == null ? chip : Tooltip(message: tooltip!, child: chip),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({required this.item});
  final HomeServiceProvider item;

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: item.phoneNumber);
    await launchUrl(uri);
  }

  Future<void> _whatsapp() async {
    final number = (item.whatsappNumber ?? item.phoneNumber)
        .replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('https://wa.me/${number.replaceAll('+', '')}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final description =
        (item.description != null && item.description!.trim().isNotEmpty)
            ? item.description!.trim()
            : (item.servicesOffered != null &&
                    item.servicesOffered!.trim().isNotEmpty)
                ? item.servicesOffered!.trim()
                : null;
    final areaLabel = [
      if (item.address != null && item.address!.trim().isNotEmpty)
        item.address!.trim(),
      if (item.city != null &&
          item.city!.trim().isNotEmpty &&
          !(item.address ?? '')
              .toLowerCase()
              .contains(item.city!.trim().toLowerCase()))
        item.city!.trim(),
    ].join(', ');
    final locationParts = <String>[
      if (areaLabel.isNotEmpty) areaLabel,
      if (item.distanceKm != null)
        '${item.distanceKm!.toStringAsFixed(1)} km away',
    ];
    final offeredTags = (item.servicesOffered ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(AppRoutes.homeServiceDetail(item.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InitialAvatar(name: item.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: t.titleMedium?.copyWith(
                                  color: context.palette.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (item.serviceCharge != null) ...[
                              const SizedBox(width: 12),
                              Text(
                                'Rs ${item.serviceCharge!.toStringAsFixed(0)}',
                                style: t.titleSmall?.copyWith(
                                  color: context.palette.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        _CategoryTag(name: item.categoryName),
                        if (locationParts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.location_on_outlined,
                                  size: 14, color: context.palette.muted),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  locationParts.join(' · '),
                                  style: t.bodySmall
                                      ?.copyWith(color: context.palette.muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (offeredTags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tag in offeredTags.take(3))
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.palette.canvas,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: context.palette.line),
                        ),
                        child: Text(
                          tag,
                          style: t.labelSmall?.copyWith(
                            color: context.palette.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (offeredTags.length > 3)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.palette.surfaceAlt,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '+${offeredTags.length - 3} more',
                          style: t.labelSmall?.copyWith(
                            color: context.palette.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (description != null) ...[
                const SizedBox(height: 10),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(color: context.palette.muted),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      label: 'Call',
                      icon: Icons.phone_outlined,
                      onPressed: _call,
                      background: context.palette.surfaceAlt,
                      foreground: context.palette.ink,
                      borderColor: context.palette.line,
                      semanticsLabel: 'Call ${item.name}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionButton(
                      label: 'WhatsApp',
                      icon: Icons.chat_outlined,
                      onPressed: _whatsapp,
                      background: _whatsappGreen,
                      foreground: Colors.white,
                      semanticsLabel: 'WhatsApp ${item.name}',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.palette.surfaceAlt,
        shape: BoxShape.circle,
        border: Border.all(color: context.palette.line),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: context.palette.ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CategoryTag extends StatelessWidget {
  const _CategoryTag({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = _tagColors(context, name);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        name,
        style: TextStyle(
          color: colors.foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

({Color background, Color foreground}) _tagColors(
    BuildContext context, String name) {
  final p = context.palette;
  final dark = Theme.of(context).brightness == Brightness.dark;
  switch (name.toLowerCase()) {
    case 'cleaning':
    case 'cleaner':
      return dark
          ? (
              background: const Color(0xFF1A2C3D),
              foreground: const Color(0xFF8FC5F7)
            )
          : (
              background: const Color(0xFFE8F2FC),
              foreground: const Color(0xFF2E6396)
            );
    case 'mover':
      return dark
          ? (
              background: const Color(0xFF2A2240),
              foreground: const Color(0xFFC9A7F5)
            )
          : (
              background: const Color(0xFFF1EAFB),
              foreground: const Color(0xFF6C46A8)
            );
    case 'electrician':
      return dark
          ? (
              background: const Color(0xFF3A2D16),
              foreground: const Color(0xFFF2C46D)
            )
          : (
              background: const Color(0xFFFBF1DC),
              foreground: const Color(0xFF8A5B0A)
            );
    case 'plumber':
      return dark
          ? (
              background: const Color(0xFF1A332D),
              foreground: const Color(0xFF7ED7C2)
            )
          : (
              background: const Color(0xFFE5F5F0),
              foreground: const Color(0xFF2C7863)
            );
    default:
      return (background: p.surfaceAlt, foreground: p.muted);
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.background,
    required this.foreground,
    this.borderColor,
    required this.semanticsLabel,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border:
                  borderColor == null ? null : Border.all(color: borderColor!),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        const SizedBox(height: 24),
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.palette.line),
          ),
          child: Icon(Icons.handyman_outlined, color: context.palette.muted),
        ),
        const SizedBox(height: 16),
        Text('No providers found, try another category.',
            style: t.titleMedium?.copyWith(color: context.palette.ink),
            textAlign: TextAlign.center),
      ],
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _SkeletonCard(),
        _SkeletonCard(),
        _SkeletonCard(),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    Widget box({double? width, required double height, double radius = 8}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: context.palette.surfaceAlt,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.palette.surfaceAlt,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    box(width: 140, height: 14),
                    const SizedBox(height: 10),
                    box(width: 72, height: 22, radius: 999),
                    const SizedBox(height: 10),
                    box(width: 120, height: 12),
                  ],
                ),
              ),
              box(width: 56, height: 14),
            ],
          ),
          const SizedBox(height: 14),
          box(width: double.infinity, height: 12),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: box(height: 44, radius: 12)),
              const SizedBox(width: 10),
              Expanded(child: box(height: 44, radius: 12)),
            ],
          ),
        ],
      ),
    );
  }
}
