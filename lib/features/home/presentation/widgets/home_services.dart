import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';

class HomeService {
  const HomeService(this.name, this.icon);
  final String name;
  final IconData icon;
}

const homeServices = [
  HomeService('Electrician', Icons.electrical_services_rounded),
  HomeService('Plumber', Icons.plumbing_rounded),
  HomeService('Mover', Icons.local_shipping_outlined),
  HomeService('Cleaning', Icons.cleaning_services_outlined),
];

/// 2-column grid of service cards.
class HomeServicesGrid extends StatelessWidget {
  const HomeServicesGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 172,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) => _ServiceCard(service: homeServices[i]),
          childCount: homeServices.length,
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});
  final HomeService service;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => ServiceRequestSheet.show(context, service),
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
              decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12)),
              child: Icon(service.icon, color: p.ink, size: 28),
            ),
            const Spacer(),
            Text(service.name, style: t.titleMedium?.copyWith(fontSize: 17), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            Divider(height: 1, color: p.line),
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.phone_outlined, size: 18, color: p.verified),
              const SizedBox(width: 8),
              Flexible(
                child: Text('Call & Book Now',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelMedium?.copyWith(color: p.verified, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Request a home service. Preview only: nothing is sent anywhere yet (no backend endpoint).
class ServiceRequestSheet extends ConsumerStatefulWidget {
  const ServiceRequestSheet({super.key, required this.service});
  final HomeService service;

  static Future<void> show(BuildContext context, HomeService service) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => ServiceRequestSheet(service: service),
      );

  @override
  ConsumerState<ServiceRequestSheet> createState() => _ServiceRequestSheetState();
}

class _ServiceRequestSheetState extends ConsumerState<ServiceRequestSheet> {
  static const _days = ['Today', 'Tomorrow', 'This week'];
  static const _slots = ['Morning', 'Afternoon', 'Evening'];

  late final TextEditingController _address =
      TextEditingController(text: ref.read(homeLocationProvider).label ?? '');
  final _notes = TextEditingController();
  String _day = 'Today';
  String _slot = 'Morning';

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final s = widget.service;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12)),
              child: Icon(s.icon, color: p.ink),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text('Book ${s.name}', style: t.headlineMedium)),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_outline_rounded, size: 18, color: p.muted),
              const SizedBox(width: 8),
              Expanded(child: Text('Preview: home services are coming soon. Your request is not sent yet.', style: t.bodySmall)),
            ]),
          ),
          const SizedBox(height: 20),
          Text('When do you need it?', style: t.labelMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in _days) FilterPill(label: d, selected: _day == d, onTap: () => setState(() => _day = d)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in _slots) FilterPill(label: d, selected: _slot == d, onTap: () => setState(() => _slot = d)),
          ]),
          const SizedBox(height: 20),
          AppTextField(label: 'Address', controller: _address, hint: 'Where should the pro come?'),
          const SizedBox(height: 16),
          AppTextField(label: 'What do you need? (optional)', controller: _notes, maxLines: 3, hint: 'e.g. Fix a leaking tap in the kitchen'),
          const SizedBox(height: 24),
          AppButton(
            label: 'Request ${s.name}',
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${s.name} requested for $_day, ${_slot.toLowerCase()} (preview).')),
              );
            },
          ),
        ]),
      ),
    );
  }
}
