import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';

class HelpCentreScreen extends StatefulWidget {
  const HelpCentreScreen({super.key});

  @override
  State<HelpCentreScreen> createState() => _HelpCentreScreenState();
}

class _HelpCentreScreenState extends State<HelpCentreScreen> {
  final _query = TextEditingController();
  int _expanded = 0;

  static const _faqs = <({String q, String a})>[
    (
      q: 'How do I pay the booking fee?',
      a: 'You can pay the booking fee only after the host accepts your booking request. Once accepted, open the booking and tap "Pay now" to complete the secure payment in the app.',
    ),
    (
      q: 'When can I see the exact address?',
      a: 'The exact address and host contact details unlock only after the booking fee is paid. Before payment, you can see the general area to help you decide.',
    ),
    (
      q: 'How do refunds work?',
      a: 'If a booking is eligible for a refund, the platform fee is non-refundable. Approved refunds are processed within 2-3 business days to the original payment method.',
    ),
    (
      q: 'How do I list a place?',
      a: 'Go to Profile and tap "Start" under "List your place". Add your location, details, photos, price, and amenities, then publish. You can edit or pause your listing anytime from My listings.',
    ),
  ];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = _query.text.trim().toLowerCase();
    final items = q.isEmpty
        ? _faqs
        : _faqs.where((f) => f.q.toLowerCase().contains(q) || f.a.toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Help centre')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search for help',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 20),
          Text('Popular questions', style: t.titleMedium),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('No results found.', style: t.bodyMedium),
            )
          else
            ...List.generate(items.length, (i) {
              final f = items[i];
              final open = _expanded == i;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _expanded = open ? -1 : i),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(f.q, style: t.titleSmall)),
                            const SizedBox(width: 12),
                            Icon(open ? Icons.remove_rounded : Icons.add_rounded,
                                color: Theme.of(context).colorScheme.onSurface),
                          ],
                        ),
                        if (open) ...[
                          const SizedBox(height: 10),
                          Text(f.a, style: t.bodyMedium),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.push(AppRoutes.contactUs),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('Still need help? Contact us'),
          ),
        ],
      ),
    );
  }
}
