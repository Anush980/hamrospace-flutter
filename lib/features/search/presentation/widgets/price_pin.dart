import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';

/// Airbnb-style price bubble. Selected = filled crimson.
class PricePin extends StatelessWidget {
  const PricePin({super.key, required this.label, required this.selected});
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedScale(
      scale: selected ? 1.12 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.primary : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? p.primary : p.inputBorder),
          boxShadow: const [
            BoxShadow(
                color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))
          ],
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : p.ink,
              ),
        ),
      ),
    );
  }
}

Marker pricePinMarker(MappedListing m,
        {required bool selected, required VoidCallback onTap}) =>
    Marker(
      point: m.point,
      width: 92,
      height: 40,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
            child: PricePin(
                label: formatRsShort(m.listing.rent), selected: selected)),
      ),
    );
