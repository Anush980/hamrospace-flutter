import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/core/widgets/pin_map_picker.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_card.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_tile.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';
import 'package:hamrospace/features/search/presentation/widgets/price_pin.dart';
import 'package:latlong2/latlong.dart';

/// Two steps:
///  1. Choose a spot: drag the map under the pin, then "Confirm Location".
///  2. Results: price pins within the radius, a draggable list, filters and a radius picker.
class MapSearchView extends ConsumerWidget {
  const MapSearchView(
      {super.key, required this.onFilters, required this.onShowList});
  final VoidCallback onFilters;
  final VoidCallback onShowList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mapSearchProvider);
    final notifier = ref.read(mapSearchProvider.notifier);

    if (!state.searched) {
      final c = state.center;
      return PinMapPicker(
        initial: c == null ? null : LatLng(c.latitude, c.longitude),
        topLeft: _RoundButton(
            icon: Icons.tune_rounded, tooltip: 'Filters', onTap: onFilters),
        topRight: _ModeChip(
            icon: Icons.view_agenda_outlined,
            label: 'Search',
            onTap: onShowList),
        onConfirm: (lat, lng, address) {
          // Results always open as a list first; the map view is one tap away.
          notifier.setShowMap(false);
          notifier.setAddress(address);
          notifier.searchAt(lat, lng);
        },
      );
    }
    if (state.showMap) return _ResultsMap(onFilters: onFilters);
    return _ResultsList(onFilters: onFilters);
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
      {required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: IconButton(
          tooltip: tooltip, icon: Icon(icon, color: p.ink), onPressed: onTap),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      elevation: 4,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: p.ink),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ]),
        ),
      ),
    );
  }
}

/// Pill with the confirmed place; tap to choose another spot.
class _LocationPill extends ConsumerWidget {
  const _LocationPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final state = ref.watch(mapSearchProvider);
    return Material(
      color: p.surface,
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: ref.read(mapSearchProvider.notifier).resetToPicking,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          child: Row(children: [
            Icon(Icons.location_on_rounded, size: 18, color: p.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(state.address ?? 'Selected area',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(color: p.ink)),
            ),
            Icon(Icons.edit_outlined, size: 16, color: p.muted),
          ]),
        ),
      ),
    );
  }
}

class _RadiusChips extends ConsumerWidget {
  const _RadiusChips();
  static const radii = [1.0, 3.0, 5.0, 10.0, 25.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mapSearchProvider);
    final notifier = ref.read(mapSearchProvider.notifier);
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final km in radii) ...[
            FilterPill(
                label: '${km.round()} km',
                selected: state.radiusKm == km,
                onTap: () => notifier.setRadius(km)),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// Default results view: the places found around the confirmed spot, nearest first.
class _ResultsList extends ConsumerWidget {
  const _ResultsList({required this.onFilters});
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final state = ref.watch(mapSearchProvider);
    final notifier = ref.read(mapSearchProvider.notifier);
    final c = state.center;
    Future<void> refresh() async {
      if (c != null) await notifier.searchAt(c.latitude, c.longitude);
    }

    final Widget body;
    if (state.loading && state.results.isEmpty) {
      body = const ListingListSkeleton();
    } else if (state.failure != null && state.results.isEmpty) {
      body = ErrorView(failure: state.failure!, onRetry: refresh);
    } else if (state.results.isEmpty) {
      body = RefreshIndicator(
        onRefresh: refresh,
        child: LayoutBuilder(
          builder: (context, box) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: box.maxHeight,
                child: EmptyView(
                  icon: Icons.search_off_rounded,
                  title: 'No places within ${state.radiusKm.round()} km',
                  message:
                      'Try a bigger radius, another spot or fewer filters.',
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: refresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: state.results.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, i) {
            final r = state.results[i];
            return ListingCard(
              listing: r.listing,
              distanceKm: r.distanceKm,
              onTap: () => context.push(AppRoutes.listing(r.listing.id)),
            );
          },
        ),
      );
    }

    return Stack(children: [
      Column(children: [
        Container(
          decoration: BoxDecoration(
              color: p.surface,
              border: Border(bottom: BorderSide(color: p.line))),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Expanded(child: _LocationPill()),
                      const SizedBox(width: 10),
                      _RoundButton(
                          icon: Icons.tune_rounded,
                          tooltip: 'Filters',
                          onTap: onFilters),
                    ]),
                    const SizedBox(height: 10),
                    const _RadiusChips(),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        state.loading
                            ? 'Finding places\u2026'
                            : '${state.results.length} place${state.results.length == 1 ? '' : 's'} within ${state.radiusKm.round()} km \u00b7 nearest first',
                        style: t.bodySmall,
                      ),
                    ),
                  ]),
            ),
          ),
        ),
        Expanded(child: body),
      ]),
      Positioned(
        left: 0,
        right: 0,
        bottom: 16,
        child: Center(
          child: _FloatingModeButton(
            icon: Icons.map_outlined,
            label: 'Map',
            onTap: () => notifier.setShowMap(true),
          ),
        ),
      ),
    ]);
  }
}

class _ResultsMap extends ConsumerStatefulWidget {
  const _ResultsMap({required this.onFilters});
  final VoidCallback onFilters;

  @override
  ConsumerState<_ResultsMap> createState() => _ResultsMapState();
}

class _ResultsMapState extends ConsumerState<_ResultsMap> {
  final _controller = MapController();
  bool _ready = false;
  bool _moved = false;
  late LatLng _camera;
  LatLng? _me;

  @override
  void initState() {
    super.initState();
    final c = ref.read(mapSearchProvider).center!;
    _camera = LatLng(c.latitude, c.longitude);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fitRadius() {
    final s = ref.read(mapSearchProvider);
    final c = s.center;
    if (!_ready || c == null) return;
    const d = Distance();
    final center = LatLng(c.latitude, c.longitude);
    final m = s.radiusKm * 1000;
    final bounds = LatLngBounds.fromPoints([
      d.offset(center, m, 0),
      d.offset(center, m, 90),
      d.offset(center, m, 180),
      d.offset(center, m, 270),
    ]);
    _controller.fitCamera(CameraFit.bounds(
        bounds: bounds, padding: const EdgeInsets.fromLTRB(32, 150, 32, 260)));
  }

  Future<void> _locate() async {
    final result = await ref.read(locationServiceProvider).currentLocation();
    if (!mounted) return;
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (pt) {
        final me = LatLng(pt.latitude, pt.longitude);
        setState(() {
          _me = me;
          _moved = false;
          _camera = me;
        });
        final n = ref.read(mapSearchProvider.notifier);
        n.setAddress('Current location');
        n.searchAt(pt.latitude, pt.longitude);
      },
    );
  }

  void _searchHere() {
    setState(() => _moved = false);
    final n = ref.read(mapSearchProvider.notifier);
    n.setAddress('Dropped pin');
    n.searchAt(_camera.latitude, _camera.longitude);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final state = ref.watch(mapSearchProvider);
    final notifier = ref.read(mapSearchProvider.notifier);

    ref.listen<MapSearchState>(mapSearchProvider, (prev, next) {
      final c = next.center;
      if (c == null) return;
      final changed = prev?.center?.latitude != c.latitude ||
          prev?.center?.longitude != c.longitude ||
          prev?.radiusKm != next.radiusKm;
      if (changed) {
        _camera = LatLng(c.latitude, c.longitude);
        _fitRadius();
      }
    });

    final center = state.center!;
    final selected = state.selected;

    return Stack(children: [
      Positioned.fill(
        child: AppMap(
          center: _camera,
          zoom: 13,
          maxZoom: 15, // prevent street-level zoom (privacy for listing locations)
          controller: _controller,
          onMapReady: () {
            _ready = true;
            _fitRadius();
          },
          onPositionChanged: (camera, hasGesture) {
            _camera = camera.center;
            if (hasGesture && !_moved) setState(() => _moved = true);
          },
          onTap: (_) => notifier.select(null),
          layersBelow: [
            CircleLayer(circles: [
              CircleMarker(
                point: LatLng(center.latitude, center.longitude),
                radius: state.radiusKm * 1000,
                useRadiusInMeter: true,
                color: p.primary.withValues(alpha: 0.08),
                borderColor: p.primary.withValues(alpha: 0.7),
                borderStrokeWidth: 2,
              ),
            ]),
          ],
          markers: [
            pinMarker(LatLng(center.latitude, center.longitude), p.primary),
            if (_me != null) myLocationMarker(_me!),
            for (final m
                in state.results.where((r) => r.listing.id != state.selectedId))
              pricePinMarker(m,
                  selected: false, onTap: () => notifier.select(m.listing.id)),
            if (selected != null)
              pricePinMarker(selected,
                  selected: true, onTap: () => notifier.select(null)),
          ],
        ),
      ),

      // Top: filters + chosen place + list switch, radius chips, status
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(children: [
              Row(children: [
                const Expanded(child: _LocationPill()),
                const SizedBox(width: 10),
                _RoundButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Filters',
                    onTap: widget.onFilters),
              ]),
              const SizedBox(height: 10),
              const _RadiusChips(),
              const SizedBox(height: 10),
              if (state.loading)
                _StatusPill(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 10),
                    Text('Finding places\u2026', style: t.labelMedium),
                  ]),
                )
              else if (_moved)
                _StatusPill(
                  onTap: _searchHere,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.search_rounded, size: 18, color: p.accent),
                    const SizedBox(width: 6),
                    Text('Search this area',
                        style: t.labelMedium?.copyWith(color: p.accent)),
                  ]),
                ),
            ]),
          ),
        ),
      ),

      Positioned(
        right: 12,
        top: 170,
        child: MapControls(controller: _controller, onLocate: _locate),
      ),

      Positioned(
        left: 0,
        right: 0,
        bottom: selected != null ? 120 : 210,
        child: Center(
          child: _FloatingModeButton(
            icon: Icons.view_agenda_outlined,
            label: 'List',
            onTap: () => notifier.setShowMap(false),
          ),
        ),
      ),

      // Bottom: tapped pin card, or the draggable results list
      if (selected != null)
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: ListingTile(
            listing: selected.listing,
            distanceKm: selected.distanceKm,
            onTap: () => context.push(AppRoutes.listing(selected.listing.id)),
            onClose: () => notifier.select(null),
          ),
        )
      else
        _ResultsSheet(state: state, onRetry: _searchHere),
    ]);
  }
}

class _FloatingModeButton extends StatelessWidget {
  const _FloatingModeButton(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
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
            Icon(icon, size: 18, color: p.canvas),
            const SizedBox(width: 8),
            Text(
              label,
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.palette.surface,
        elevation: 4,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: child),
        ),
      );
}

/// Airbnb-style draggable sheet with every place found, nearest first.
class _ResultsSheet extends StatelessWidget {
  const _ResultsSheet({required this.state, required this.onRetry});
  final MapSearchState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final results = state.results;

    final String title;
    if (state.loading) {
      title = 'Searching\u2026';
    } else if (state.failure != null) {
      title = 'Something went wrong';
    } else if (results.isEmpty) {
      title = 'No places within ${state.radiusKm.round()} km';
    } else {
      title =
          '${results.length} place${results.length == 1 ? '' : 's'} within ${state.radiusKm.round()} km';
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.26,
      minChildSize: 0.12,
      maxChildSize: 0.92,
      snap: true,
      snapSizes: const [0.12, 0.30, 0.92],
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: p.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 16)
          ],
        ),
        child: CustomScrollView(
          controller: scroll,
          slivers: [
            SliverToBoxAdapter(
              child: Column(children: [
                const SizedBox(height: 10),
                Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: p.inputBorder,
                        borderRadius: BorderRadius.circular(4))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(children: [
                    Expanded(child: Text(title, style: t.titleMedium)),
                    if (state.failure != null)
                      TextButton(
                          onPressed: onRetry, child: const Text('Retry')),
                  ]),
                ),
              ]),
            ),
            if (!state.loading && results.isEmpty && state.failure == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Try a bigger radius or loosen the filters.',
                      style: t.bodyMedium, textAlign: TextAlign.center),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList.separated(
                itemCount: results.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) => ListingCard(
                  listing: results[i].listing,
                  onTap: () =>
                      context.push(AppRoutes.listing(results[i].listing.id)),
                  distanceKm: results[i].distanceKm,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
