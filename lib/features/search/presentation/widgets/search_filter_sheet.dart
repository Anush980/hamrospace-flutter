import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';

/// Filters: price range, property type, and amenities.
class SearchFilterSheet extends ConsumerStatefulWidget {
  const SearchFilterSheet({super.key});

  static Future<void> show(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => const FractionallySizedBox(
          heightFactor: 0.92,
          child: SearchFilterSheet(),
        ),
      );

  @override
  ConsumerState<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends ConsumerState<SearchFilterSheet> {
  static const double _maxPrice = 200000;

  late RangeValues _price;
  late PropertyType? _type;
  late Set<String> _amenities;

  @override
  void initState() {
    super.initState();
    final f = ref.read(searchFilterProvider);
    _price = RangeValues(
        (f.minPrice ?? 0).toDouble(), (f.maxPrice ?? _maxPrice).toDouble());
    _type = f.propertyType;
    _amenities = {...f.amenityIds};
  }

  void _reset() => setState(() {
        _price = const RangeValues(0, _maxPrice);
        _type = null;
        _amenities = {};
      });

  Future<void> _apply() async {
    final current = ref.read(searchFilterProvider);
    ref.read(searchFilterProvider.notifier).update(current.copyWith(
          minPrice: _price.start <= 0 ? null : _price.start.round(),
          maxPrice: _price.end >= _maxPrice ? null : _price.end.round(),
          propertyType: _type,
          amenityIds: _amenities.toList(),
        ));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final amenities = ref.watch(amenitiesProvider);

    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleMedium),
            const SizedBox(height: 12),
            child,
          ]),
        );

    final priceLabel = '${formatRs(_price.start)} \u2013 '
        '${_price.end >= _maxPrice ? '${formatRs(_maxPrice)}+' : formatRs(_price.end)}';

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Text('Filters', style: t.headlineMedium),
          const Spacer(),
          TextButton(onPressed: _reset, child: const Text('Clear all')),
        ]),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          children: [
            section(
              'Price range',
              Column(children: [
                Align(
                    alignment: Alignment.centerLeft,
                    child: Text(priceLabel,
                        style: t.bodyLarge?.copyWith(color: p.ink))),
                RangeSlider(
                  values: _price,
                  min: 0,
                  max: _maxPrice,
                  divisions: 200,
                  activeColor: p.ink,
                  inactiveColor: p.line,
                  onChanged: (v) => setState(() => _price = v),
                ),
              ]),
            ),
            section(
              'Property type',
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilterPill(
                    label: 'Any',
                    selected: _type == null,
                    onTap: () => setState(() => _type = null)),
                for (final type in PropertyType.values)
                  FilterPill(
                      label: type.label,
                      selected: _type == type,
                      onTap: () => setState(() => _type = type)),
              ]),
            ),
            section(
              'Amenities',
              amenities.when(
                loading: () => const Center(
                    child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator())),
                error: (_, __) => Row(children: [
                  Expanded(
                      child: Text('Could not load amenities.',
                          style: t.bodyMedium)),
                  TextButton(
                      onPressed: () => ref.invalidate(amenitiesProvider),
                      child: const Text('Retry')),
                ]),
                data: (list) => list.isEmpty
                    ? Text('No amenities available.', style: t.bodyMedium)
                    : Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final a in list)
                          FilterPill(
                            label: a.name,
                            selected: _amenities.contains(a.id),
                            onTap: () => setState(() =>
                                _amenities.contains(a.id)
                                    ? _amenities.remove(a.id)
                                    : _amenities.add(a.id)),
                          ),
                      ]),
              ),
            ),
          ],
        ),
      ),
      Container(
        decoration:
            BoxDecoration(border: Border(top: BorderSide(color: p.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: AppButton(label: 'Show results', onPressed: _apply),
          ),
        ),
      ),
    ]);
  }
}
