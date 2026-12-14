import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';

class HomeService {
  const HomeService(this.name, this.icon);
  final String name;
  final IconData icon;
}

const homeServices = [
  HomeService('Electrician', Icons.electrical_services_rounded),
  HomeService('Mover', Icons.local_shipping_outlined),
  HomeService('Plumber', Icons.plumbing_rounded),
  HomeService('Cleaning', Icons.cleaning_services_outlined),
];

IconData iconForKey(String? key) {
  switch (key) {
    case 'electrical_services':
      return Icons.electrical_services_rounded;
    case 'plumbing':
      return Icons.plumbing_rounded;
    case 'local_shipping':
      return Icons.local_shipping_outlined;
    case 'cleaning_services':
      return Icons.cleaning_services_outlined;
    case 'format_paint':
      return Icons.format_paint_outlined;
    case 'handyman':
      return Icons.handyman_outlined;
    default:
      return Icons.home_repair_service_outlined;
  }
}

const _preferredOrder = ['Electrician', 'Mover', 'Plumber', 'Cleaning'];

List<ServiceCategory> _orderedCategories(List<ServiceCategory> cats) {
  final byName = {for (final c in cats) c.name.toLowerCase(): c};
  final result = <ServiceCategory>[];
  for (final name in _preferredOrder) {
    final c = byName.remove(name.toLowerCase());
    if (c != null) result.add(c);
  }
  // append any other active categories (except removed ones) in stable order
  result.addAll(byName.values.where((c) => c.name.toLowerCase() != 'carpenter'));
  return result;
}

/// 2-column grid: 3 top services + Explore all.
class HomeServicesGrid extends ConsumerWidget {
  const HomeServicesGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(serviceCategoriesProvider);
    return async.when(
      data: (cats) {
        final ordered = _orderedCategories(cats);
        final top = ordered.take(3).toList();
        if (top.isEmpty) return _staticGrid(context);
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 172,
            ),
            delegate: SliverChildListDelegate([
              for (final c in top)
                _ServiceCard(
                  name: c.name,
                  icon: iconForKey(c.iconKey),
                  subtitle: 'Call & Book Now',
                  subtitleIcon: Icons.phone_outlined,
                  onTap: () => context.push(AppRoutes.homeServices, extra: {
                    'categoryId': c.id,
                    'categoryName': c.name,
                  }),
                ),
              _ServiceCard(
                name: 'Explore all',
                icon: Icons.grid_view_rounded,
                subtitle: 'See all services',
                subtitleIcon: Icons.arrow_forward_rounded,
                onTap: () => context.push(AppRoutes.homeServices),
                highlight: true,
              ),
            ]),
          ),
        );
      },
      loading: () => _staticGrid(context),
      error: (_, __) => _staticGrid(context),
    );
  }

  Widget _staticGrid(BuildContext context) {
    final items = const [
      HomeService('Electrician', Icons.electrical_services_rounded),
      HomeService('Mover', Icons.local_shipping_outlined),
      HomeService('Plumber', Icons.plumbing_rounded),
    ];
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 172,
        ),
        delegate: SliverChildListDelegate([
          for (final s in items)
            _ServiceCard(
              name: s.name,
              icon: s.icon,
              subtitle: 'Call & Book Now',
              subtitleIcon: Icons.phone_outlined,
              onTap: () => context.push(AppRoutes.homeServices),
            ),
          _ServiceCard(
            name: 'Explore all',
            icon: Icons.grid_view_rounded,
            subtitle: 'See all services',
            subtitleIcon: Icons.arrow_forward_rounded,
            onTap: () => context.push(AppRoutes.homeServices),
            highlight: true,
          ),
        ]),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.name,
    required this.icon,
    required this.onTap,
    required this.subtitle,
    required this.subtitleIcon,
    this.highlight = false,
  });
  final String name;
  final IconData icon;
  final VoidCallback onTap;
  final String subtitle;
  final IconData subtitleIcon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final accent = highlight ? p.ink : p.verified;
    return Material(
      color: highlight ? p.surfaceAlt : p.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: highlight ? p.surface : p.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: p.ink, size: 28),
            ),
            const Spacer(),
            Text(name, style: t.titleMedium?.copyWith(fontSize: 17), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            Divider(height: 1, color: p.line),
            const SizedBox(height: 10),
            Row(children: [
              Icon(subtitleIcon, size: 18, color: accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelMedium?.copyWith(color: accent, fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
