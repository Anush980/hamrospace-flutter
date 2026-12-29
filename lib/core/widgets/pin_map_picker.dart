import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/services/place_search_service.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/animated_pin.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:latlong2/latlong.dart';

/// "Choose a spot" screen.
///  - Search for a school, landmark, street or area and tap a result: the map jumps there.
///  - Or drag the map under the fixed pin (it lifts while dragging and drops with a bounce).
///  - "My location" centres on you and fills the address automatically.
/// The address updates by itself when the map settles. Tap Confirm to use the spot.
class PinMapPicker extends ConsumerStatefulWidget {
  const PinMapPicker({
    super.key,
    required this.onConfirm,
    this.confirmLabel = 'Confirm Location',
    this.onSkip,
    this.skipLabel = 'Skip',
    this.onBack,
    this.backLabel = 'Back',
    this.initial,
    this.initialAddress,
    this.requireAddress = false,
    this.topLeft,
    this.topRight,
    this.autoLocate = true,
    this.showSearch = true,
    this.searchHint = 'Search school, landmark or area',
  });

  final void Function(double latitude, double longitude, String? address)
      onConfirm;
  final String confirmLabel;
  final VoidCallback? onSkip;
  final String skipLabel;
  final VoidCallback? onBack;
  final String backLabel;
  final LatLng? initial;
  final String? initialAddress;
  final bool requireAddress;
  final Widget? topLeft;
  final Widget? topRight;
  final bool autoLocate;
  final bool showSearch;
  final String searchHint;

  @override
  ConsumerState<PinMapPicker> createState() => _PinMapPickerState();
}

class _PinMapPickerState extends ConsumerState<PinMapPicker> {
  final _controller = MapController();
  final _query = TextEditingController();
  final _addressController = TextEditingController();
  final _focus = FocusNode();

  late LatLng _center = widget.initial ??
      LatLng(GeoPoint.kathmandu.latitude, GeoPoint.kathmandu.longitude);
  LatLng? _me;
  bool _moving = false;
  bool _resolving = true;
  String? _address;
  bool _addressEdited = false;
  Timer? _settle;
  int _gen = 0;

  // search
  Timer? _debounce;
  int _searchGen = 0;
  bool _searching = false;
  List<PlaceResult> _results = const [];
  bool _useLabel =
      false; // keep a tapped search result's name as the address until the map is dragged

  @override
  void initState() {
    super.initState();
    _address = widget.initialAddress?.trim().isEmpty == true
        ? null
        : widget.initialAddress?.trim();
    _addressController.text = _address ?? '';
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _settle?.cancel();
    _debounce?.cancel();
    _query.dispose();
    _addressController.dispose();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ---------------- map ----------------

  void _onMapReady() {
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 400), _settled);
    if (widget.autoLocate && widget.initial == null) _locate(silent: true);
  }

  void _onPosition(MapCamera camera, bool hasGesture) {
    _center = camera.center;
    if (hasGesture) {
      _useLabel = false;
      _addressEdited = false;
      if (!_moving) setState(() => _moving = true);
    }
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 350), _settled);
  }

  void _settled() {
    if (!mounted) return;
    if (_moving) setState(() => _moving = false);
    if (!_useLabel) _resolveAddress();
  }

  Future<void> _resolveAddress() async {
    final gen = ++_gen;
    final c = _center;
    setState(() => _resolving = true);
    final a = await ref
        .read(reverseGeocoderProvider)
        .addressFor(c.latitude, c.longitude);
    if (!mounted || gen != _gen) return;
    setState(() {
      _resolving = false;
      if (!_addressEdited && a != null && a.trim().isNotEmpty) {
        _address = a.trim();
        _addressController.text = _address!;
      }
    });
  }

  Future<void> _locate({bool silent = false}) async {
    final result = await ref.read(locationServiceProvider).currentLocation();
    if (!mounted) return;
    result.fold(
      (f) {
        if (!silent) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(f.displayMessage)));
        }
      },
      (pt) {
        final me = LatLng(pt.latitude, pt.longitude);
        setState(() {
          _me = me;
          _useLabel = false; // the address is looked up for your position
          _addressEdited = false;
        });
        _controller.move(me, 16.5);
      },
    );
  }

  // ---------------- search ----------------

  void _onQuery(String text) {
    _debounce?.cancel();
    if (text.trim().length < 3) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(text));
  }

  Future<void> _search(String text) async {
    final gen = ++_searchGen;
    final res = await ref.read(placeSearchServiceProvider).search(
          text,
          nearLat: _center.latitude,
          nearLng: _center.longitude,
        );
    if (!mounted || gen != _searchGen) return;
    setState(() {
      _results = res;
      _searching = false;
    });
  }

  void _pick(PlaceResult r) {
    _focus.unfocus();
    _query.text = r.title;
    final point = LatLng(r.latitude, r.longitude);
    setState(() {
      _results = const [];
      _useLabel = true;
      _address = r.label;
      _addressController.text = r.label;
      _addressEdited = false;
      _resolving = false;
      _center = point;
    });
    _controller.move(point, 17);
  }

  void _clearSearch() {
    _query.clear();
    _debounce?.cancel();
    _searchGen++;
    setState(() {
      _results = const [];
      _searching = false;
    });
  }

  IconData _iconFor(String? kind) => switch (kind) {
        'school' => Icons.school_outlined,
        'hotel' => Icons.hotel_outlined,
        'shop' => Icons.storefront_outlined,
        'transport' => Icons.directions_bus_outlined,
        'health' => Icons.local_hospital_outlined,
        'food' => Icons.restaurant_outlined,
        'worship' => Icons.temple_hindu_outlined,
        _ => Icons.place_outlined,
      };

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final showPanel =
        widget.showSearch && _focus.hasFocus && _query.text.trim().length >= 3;
    final addressValue = _addressController.text.trim();
    final canConfirm = !_moving && (!widget.requireAddress || addressValue.isNotEmpty);

    return Column(children: [
      Expanded(
        child: Stack(children: [
          Positioned.fill(
            child: AppMap(
              center: _center,
              zoom: 16,
              controller: _controller,
              onMapReady: _onMapReady,
              onPositionChanged: _onPosition,
              markers: [if (_me != null) myLocationMarker(_me!)],
            ),
          ),
          Center(
              child: IgnorePointer(child: AnimatedCenterPin(lifted: _moving))),
          Positioned(
            right: 12,
            bottom: 14,
            child: Material(
              color: p.surface,
              elevation: 4,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'My location',
                icon: Icon(Icons.near_me_rounded, color: p.primary),
                onPressed: _locate,
              ),
            ),
          ),
          // Top overlay: [left button] [search field], then results, then [right button]
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        if (widget.topLeft != null) ...[
                          widget.topLeft!,
                          const SizedBox(width: 10)
                        ],
                        if (widget.showSearch)
                          Expanded(
                            child: Material(
                              color: p.surface,
                              elevation: 4,
                              borderRadius: BorderRadius.circular(14),
                              child: TextField(
                                controller: _query,
                                focusNode: _focus,
                                onChanged: _onQuery,
                                textInputAction: TextInputAction.search,
                                style: t.bodyLarge?.copyWith(color: p.ink),
                                decoration: InputDecoration(
                                  hintText: widget.searchHint,
                                  hintStyle:
                                      t.bodyMedium?.copyWith(color: p.muted),
                                  prefixIcon: Icon(Icons.search_rounded,
                                      color: p.muted),
                                  suffixIcon: _query.text.isEmpty
                                      ? null
                                      : IconButton(
                                          icon: Icon(Icons.close_rounded,
                                              color: p.muted),
                                          onPressed: _clearSearch,
                                        ),
                                  filled: true,
                                  fillColor: p.surface,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none),
                                  enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide:
                                        BorderSide(color: p.accent, width: 1.5),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        if (widget.topRight != null && !widget.showSearch)
                          widget.topRight!,
                      ]),
                      if (showPanel) ...[
                        const SizedBox(height: 8),
                        Material(
                          color: p.surface,
                          elevation: 6,
                          borderRadius: BorderRadius.circular(14),
                          clipBehavior: Clip.antiAlias,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 320),
                            child: _searching && _results.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Center(
                                        child: SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2.5))),
                                  )
                                : _results.isEmpty
                                    ? Padding(
                                        padding: const EdgeInsets.all(18),
                                        child: Text(
                                            'No places found. Try another name, or move the map.',
                                            style: t.bodyMedium),
                                      )
                                    : ListView.separated(
                                        shrinkWrap: true,
                                        padding: EdgeInsets.zero,
                                        itemCount: _results.length,
                                        separatorBuilder: (_, __) =>
                                            Divider(height: 1, color: p.line),
                                        itemBuilder: (_, i) {
                                          final r = _results[i];
                                          return ListTile(
                                            dense: true,
                                            leading: Icon(_iconFor(r.kind),
                                                color: p.accent),
                                            title: Text(r.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: t.titleSmall),
                                            subtitle: r.subtitle.isEmpty
                                                ? null
                                                : Text(r.subtitle,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: t.bodySmall),
                                            onTap: () => _pick(r),
                                          );
                                        },
                                      ),
                          ),
                        ),
                      ],
                      if (widget.topRight != null &&
                          widget.showSearch &&
                          !showPanel) ...[
                        const SizedBox(height: 8),
                        Align(
                            alignment: Alignment.centerRight,
                            child: widget.topRight!),
                      ],
                    ]),
              ),
            ),
          ),
        ]),
      ),
      Container(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: BorderSide(color: p.line)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, -2))
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Icon(Icons.location_on_rounded, color: p.primary, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('map-address-field'),
                    controller: _addressController,
                    onChanged: (value) {
                      setState(() {
                        _addressEdited = true;
                        _address = value.trim().isEmpty ? null : value.trim();
                      });
                    },
                    maxLines: 2,
                    minLines: 1,
                    style: t.bodyLarge?.copyWith(color: p.ink),
                    decoration: InputDecoration(
                      hintText: _resolving
                          ? 'Finding address\u2026'
                          : 'Enter address (required)',
                      hintStyle: t.bodyLarge?.copyWith(color: p.muted),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              if (widget.onBack == null && widget.onSkip == null)
                AppButton(
                  label: widget.confirmLabel,
                  onPressed: canConfirm
                      ? () => widget.onConfirm(
                          _center.latitude,
                          _center.longitude,
                          addressValue.isEmpty ? null : addressValue)
                      : null,
                )
              else
                Row(children: [
                  if (widget.onBack != null) ...[
                    Expanded(
                      child: AppButton(
                        label: widget.backLabel,
                        variant: AppButtonVariant.secondary,
                        onPressed: widget.onBack,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  if (widget.onSkip != null) ...[
                    Expanded(
                      child: AppButton(
                        label: widget.skipLabel,
                        variant: AppButtonVariant.secondary,
                        onPressed: _moving ? null : widget.onSkip,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: widget.onBack == null && widget.onSkip != null ? 2 : 1,
                    child: AppButton(
                      label: widget.confirmLabel,
                      onPressed: canConfirm
                          ? () => widget.onConfirm(
                              _center.latitude,
                              _center.longitude,
                              addressValue.isEmpty ? null : addressValue)
                          : null,
                    ),
                  ),
                ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}
