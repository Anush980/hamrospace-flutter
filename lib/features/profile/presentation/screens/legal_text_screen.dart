import 'package:flutter/material.dart';

class LegalSection {
  const LegalSection({required this.title, required this.body});
  final String title;
  final String body;
}

class LegalTextScreen extends StatefulWidget {
  const LegalTextScreen({
    super.key,
    required this.title,
    required this.lastUpdated,
    required this.sections,
  });

  final String title;
  final String lastUpdated;
  final List<LegalSection> sections;

  @override
  State<LegalTextScreen> createState() => _LegalTextScreenState();
}

class _LegalTextScreenState extends State<LegalTextScreen> {
  int _expanded = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Last updated: ${widget.lastUpdated}', style: t.bodySmall),
          const SizedBox(height: 16),
          for (var i = 0; i < widget.sections.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _expanded = _expanded == i ? -1 : i),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(widget.sections[i].title, style: t.titleSmall)),
                          const SizedBox(width: 12),
                          Icon(
                            _expanded == i ? Icons.remove_rounded : Icons.add_rounded,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ],
                      ),
                      if (_expanded == i) ...[
                        const SizedBox(height: 10),
                        Text(widget.sections[i].body, style: t.bodyMedium),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalTextScreen(
      title: 'Terms and conditions',
      lastUpdated: 'December 9, 2026',
      sections: [
        LegalSection(
          title: 'Using HamroSpace',
          body:
              'HamroSpace connects guests and hosts for rental stays and spaces in Nepal. By using the app, you agree to provide accurate information, use the service lawfully, and respect other users and their property.',
        ),
        LegalSection(
          title: 'Bookings and payments',
          body:
              'A host must accept a booking request before the guest can pay. The booking fee is collected through the app only after acceptance. The platform fee is non-refundable. Guest contact details and the exact property address unlock only after the booking fee is paid.',
        ),
        LegalSection(
          title: 'Cancellations and refunds',
          body:
              'Refund eligibility depends on the booking status and applicable policy. The platform fee is non-refundable. When a refund is approved, it is processed within 2-3 business days to the original payment method.',
        ),
        LegalSection(
          title: 'Listings and host responsibilities',
          body:
              'Hosts are responsible for providing accurate listing details, pricing, availability, and property rules. HamroSpace may remove listings that are misleading, unsafe, or violate these terms.',
        ),
        LegalSection(
          title: 'Contact',
          body:
              'For questions about these terms, contact HamroSpace support through the Contact us page in the app.',
        ),
      ],
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalTextScreen(
      title: 'Privacy policy',
      lastUpdated: 'December 9, 2026',
      sections: [
        LegalSection(
          title: 'Information we collect',
          body:
              'We collect information you provide, such as your name, email, phone number, profile photo, listings, bookings, and messages needed to provide the service. We also collect basic device and usage information to keep the app reliable and secure.',
        ),
        LegalSection(
          title: 'How we use information',
          body:
              'We use your information to create and manage your account, process bookings and payments, show listings, communicate important updates, prevent fraud, and improve HamroSpace.',
        ),
        LegalSection(
          title: 'Sharing information',
          body:
              'We share information only when needed to provide the service. For example, guest contact details and exact address are shared only after the booking fee is paid. We may also share information with payment and service providers, or when required by law.',
        ),
        LegalSection(
          title: 'Your choices',
          body:
              'You can update your profile information in Account settings. You may request help with your account or data by contacting HamroSpace support.',
        ),
      ],
    );
  }
}
