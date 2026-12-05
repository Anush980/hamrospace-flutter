import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';

/// Filters: price range, property type, verified hosts, amenities and (list mode) distance.
class SearchFilterSheet extends ConsumerStatefulWidget {
  const SearchFilterSheet({super.key, required this.showDistance});

  /// Map mode has its own radius chips, so the sheet hides the distance section there.
  final bool showDistance;

  static Future<void> show(BuildContext context,
          {required bool showDistance}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.92,
          child: SearchFilterSheet(showDistance: showDistance),
        ),
      );

  @override
  ConsumerState<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends ConsumerState<SearchFilterSheet> {
  static const double _maxPrice = 200000;

  late RangeValues _price;
  late PropertyType? _type;
  late bool _verified;
  late Set<String> _amenities;
  late bool _nearMe;
  late double _radius;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    final f = ref.read(searchFilterProvider);
    _price = RangeValues(
        (f.minPrice ?? 0).toDouble(), (f.maxPrice ?? _maxPrice).toDouble());
    _type = f.propertyType;
    _verified = f.verifiedOnly == true;
    _amenities = {...f.amenityIds};
    _nearMe = f.latitude != null;
    _radius = f.radiusKm ?? 5;
  }

  void _reset() => setState(() {
        _price = const RangeValues(0, _maxPrice);
        _type = null;
        _verified = false;
        _amenities = {};
        _nearMe = false;
        _radius = 5;
      });

  Future<void> _apply() async {
    final current = ref.read(searchFilterProvider);
    double? lat = current.latitude;
    double? lng = current.longitude;
    String? notice;

    if (widget.showDistance) {
      // Device location is only used when the user explicitly turns on
      // "Near my location"; nearest itself never grabs it automatically.
      if (_nearMe && (lat == null || lng == null)) {
        setState(() => _applying = true);
        final result =
            await ref.read(locationServiceProvider).currentLocation();
        if (!mounted) return;
        setState(() => _applying = false);
        result.fold(
          (failure) => notice = failure.displayMessage,
          (pt) {
            lat = pt.latitude;
            lng = pt.longitude;
          },
        );
      }
      if (!_nearMe) {
        lat = null;
        lng = null;
      }

      // Nearest can use an explicit filter location or the spot confirmed on
      // the Map tab. Without either, fall back to best match.
      if (ref.read(searchSortProvider).isNearest) {
        final hasPoint = (lat != null && lng != null) ||
            ref.read(mapSearchProvider).center != null;
        if (!hasPoint) {
          ref.read(searchSortProvider.notifier).setSort(SearchSort.bestMatch);
          notice =
              'Pick a spot on the Map to use Nearest. Showing best matches.';
        }
      }
    }

    if (notice != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(notice!)));
    }

    ref.read(searchFilterProvider.notifier).update(current.copyWith(
          minPrice: _price.start <= 0 ? null : _price.start.round(),
          maxPrice: _price.end >= _maxPrice ? null : _price.end.round(),
          propertyType: _type,
          verifiedOnly: _verified ? true : null,
          amenityIds: _amenities.toList(),
          latitude: widget.showDistance ? lat : current.latitude,
          longitude: widget.showDistance ? lng : current.longitude,
          radiusKm: widget.showDistance
              ? (lat != null ? _radius : null)
              : current.radiusKm,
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
                  activeColor: p.primary,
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
              'Hosts',
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Verified hosts only',
                    style: t.bodyLarge?.copyWith(color: p.ink)),
                value: _verified,
                activeColor: p.primary,
                onChanged: (v) => setState(() => _verified = v),
              ),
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
            if (widget.showDistance)
              section(
                'Distance',
                Column(children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Near my location',
                        style: t.bodyLarge?.copyWith(color: p.ink)),
                    value: _nearMe,
                    activeColor: p.primary,
                    onChanged: (v) => setState(() => _nearMe = v),
                  ),
                  if (_nearMe) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Within ${_radius.round()} km',
                          style: t.bodyLarge?.copyWith(color: p.ink)),
                    ),
                    Slider(
                      value: _radius,
                      min: 1,
                      max: 50,
                      divisions: 49,
                      activeColor: p.primary,
                      inactiveColor: p.line,
                      onChanged: (v) => setState(() => _radius = v),
                    ),
                  ],
                ]),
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
            child: AppButton(
                label: 'Show results', loading: _applying, onPressed: _apply),
          ),
        ),
      ),
    ]);
  }
}
