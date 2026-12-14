import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/core/widgets/app_map.dart';

/// "Where you'll be": a circle around the general area, no pin and no street.
/// The exact address is shown only after a booking is accepted.
class ApproxLocationCard extends StatelessWidget {
  const ApproxLocationCard(
      {super.key,
      required this.listingId,
      required this.latitude,
      required this.longitude});
  final String listingId;
  final double latitude;
  final double longitude;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final center = fuzzPoint(listingId, latitude, longitude);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
        color: p.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        SizedBox(
          height: 200,
          child: IgnorePointer(
            child: AppMap(
              center: center,
              zoom: 14.3,
              interactive: false,
              layersBelow: [
                CircleLayer(circles: [
                  CircleMarker(
                    point: center,
                    radius: approxRadiusMeters,
                    useRadiusInMeter: true,
                    color: p.primary.withValues(alpha: 0.16),
                    borderColor: p.primary,
                    borderStrokeWidth: 2,
                  ),
                ]),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline_rounded, size: 20, color: p.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Approximate area. The exact address is shared once your booking fee is paid.',
                style: t.bodyMedium,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
