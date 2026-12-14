import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  static const _phone = '+9779826999469';
  static const _phoneDisplay = '+977 9826999469';
  static const _whatsapp = '9779826999469';
  static const _email = 'hello@anushstha.com.np';

  Future<void> _launch(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Contact us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            'Need help? Reach our team through any of the options below.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 16),
          _ContactRow(
            icon: Icons.call_outlined,
            label: 'Call us',
            value: _phoneDisplay,
            onTap: () => _launch(Uri(scheme: 'tel', path: _phone)),
          ),
          const SizedBox(height: 10),
          _ContactRow(
            icon: Icons.chat_outlined,
            label: 'WhatsApp',
            value: _phoneDisplay,
            onTap: () => _launch(Uri.parse('https://wa.me/$_whatsapp')),
          ),
          const SizedBox(height: 10),
          _ContactRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: _email,
            onTap: () => _launch(Uri(scheme: 'mailto', path: _email)),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF23262E)
                      : const Color(0xFFF0F1F4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: scheme.onSurface, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.titleSmall),
                    const SizedBox(height: 2),
                    Text(value, style: t.bodyMedium),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: scheme.onSurface.withValues(alpha: 0.55)),
            ],
          ),
        ),
      ),
    );
  }
}
