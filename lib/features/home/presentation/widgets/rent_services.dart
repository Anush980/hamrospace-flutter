import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';

IconData propertyTypeIcon(PropertyType t) => switch (t) {
      PropertyType.room => Icons.bed_outlined,
      PropertyType.flat => Icons.business_outlined,
      PropertyType.apartment => Icons.apartment_rounded,
      PropertyType.house => Icons.home_outlined,
      PropertyType.hostel => Icons.groups_outlined,
      PropertyType.land => Icons.terrain_outlined,
      PropertyType.shutter => Icons.storefront_outlined,
      PropertyType.warehouse => Icons.warehouse_outlined,
      PropertyType.building => Icons.location_city_outlined,
      PropertyType.other => Icons.category_outlined,
    };

/// Row of property types. Tapping one opens Search with that type already selected.
class RentServicesRow extends ConsumerWidget {
  const RentServicesRow({super.key});

  static const _types = [PropertyType.room, PropertyType.flat, PropertyType.apartment, PropertyType.house];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        for (final type in _types)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                final types = ref.read(listingTypesProvider).valueOrNull ?? const [];
                final code = switch (type) {
                  PropertyType.apartment => 'APARTMENT',
                  PropertyType.flat => 'FLAT',
                  PropertyType.room => 'ROOM',
                  PropertyType.house => 'HOUSE',
                  PropertyType.hostel => 'HOSTEL',
                  PropertyType.land => 'LAND',
                  PropertyType.shutter => 'SHUTTER',
                  PropertyType.warehouse => 'WAREHOUSE',
                  PropertyType.building => 'BUILDING',
                  PropertyType.other => 'OTHER',
                };
                final match = types.where((t) => t.code == code).firstOrNull;
                ref.read(searchFilterProvider.notifier).update(
                    ListingFilter(listingTypeId: match?.id, propertyType: type));
                context.go(AppRoutes.search);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(14)),
                    child: Icon(propertyTypeIcon(type), size: 36, color: p.ink),
                  ),
                  const SizedBox(height: 8),
                  Text(type == PropertyType.house ? 'Housing' : type.label, style: t.bodyMedium?.copyWith(color: p.body)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
