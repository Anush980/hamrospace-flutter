import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';

const _whatsapp = Color(0xFF22A263);

class HomeServiceDetailScreen extends ConsumerWidget {
  const HomeServiceDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(homeServiceDetailProvider(id));
    return Scaffold(
      backgroundColor: context.palette.canvas,
      appBar: AppBar(
        backgroundColor: context.palette.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Go back',
          onPressed: () => context.pop(),
          icon: Icon(Icons.arrow_back_rounded, color: context.palette.ink),
        ),
        title: Text(
          'Service provider',
          style: TextStyle(
              color: context.palette.ink, fontWeight: FontWeight.w700),
        ),
      ),
      body: async.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: context.palette.ink),
        ),
        error: (e, _) => ErrorView(
          failure: e is Failure
              ? e
              : Failure(type: FailureType.unknown, message: e.toString()),
          onRetry: () => ref.invalidate(homeServiceDetailProvider(id)),
        ),
        data: (p) => _Body(provider: p),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.provider});
  final HomeServiceProvider provider;

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: provider.phoneNumber);
    await launchUrl(uri);
  }

  Future<void> _whatsapp() async {
    final number = (provider.whatsappNumber ?? provider.phoneNumber)
        .replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('https://wa.me/${number.replaceAll('+', '')}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final area = (provider.city != null && provider.city!.trim().isNotEmpty)
        ? provider.city!.trim()
        : (provider.address != null && provider.address!.trim().isNotEmpty)
            ? provider.address!.trim()
            : null;
    final about = _mergedAbout(provider);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Center(
                child: _InitialAvatar(name: provider.name, radius: 44),
              ),
              const SizedBox(height: 16),
              Text(
                provider.name,
                textAlign: TextAlign.center,
                style: t.headlineSmall?.copyWith(
                  color: context.palette.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                provider.categoryName,
                textAlign: TextAlign.center,
                style: t.bodyLarge?.copyWith(
                  color: context.palette.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (area != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 16, color: context.palette.muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        area,
                        textAlign: TextAlign.center,
                        style: t.bodyMedium
                            ?.copyWith(color: context.palette.muted),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  if (provider.serviceCharge != null)
                    Expanded(
                      child: _StatBox(
                        label: 'Charge',
                        value:
                            'Rs ${provider.serviceCharge!.toStringAsFixed(0)}',
                      ),
                    ),
                  if (provider.serviceCharge != null &&
                      provider.distanceKm != null)
                    const SizedBox(width: 12),
                  if (provider.distanceKm != null)
                    Expanded(
                      child: _StatBox(
                        label: 'Distance',
                        value: '${provider.distanceKm!.toStringAsFixed(1)} km',
                      ),
                    ),
                ],
              ),
              if (provider.servicesOffered != null &&
                  provider.servicesOffered!.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                _InfoCard(
                  title: 'Services offered',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in provider.servicesOffered!
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty))
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: context.palette.canvas,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: context.palette.line),
                          ),
                          child: Text(
                            item,
                            style: t.bodySmall?.copyWith(
                              color: context.palette.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (about != null) ...[
                const SizedBox(height: 16),
                _InfoCard(
                  title: 'About',
                  child: Text(
                    about,
                    style: t.bodyMedium?.copyWith(
                      color: context.palette.muted,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _InfoCard(
                title: 'Contact',
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Phone and WhatsApp',
                        style: t.bodyMedium
                            ?.copyWith(color: context.palette.muted),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        provider.phoneNumber,
                        textAlign: TextAlign.right,
                        style: t.bodyMedium?.copyWith(
                          color: context.palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _BottomBar(onCall: _call, onWhatsApp: _whatsapp),
      ],
    );
  }

  static String? _mergedAbout(HomeServiceProvider p) {
    final desc = p.description?.trim();
    final services = p.servicesOffered?.trim();
    final hasDesc = desc != null && desc.isNotEmpty;
    final hasServices = services != null && services.isNotEmpty;
    if (hasDesc && hasServices) {
      // Avoid repeating the same text.
      final descLower = desc.toLowerCase();
      final servicesLower = services.toLowerCase();
      if (descLower == servicesLower || descLower.contains(servicesLower)) {
        return desc;
      }
      if (servicesLower.contains(descLower)) return services;
      return '$desc\n\n$services';
    }
    if (hasDesc) return desc;
    if (hasServices) return services;
    return null;
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name, required this.radius});
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.palette.surfaceAlt,
        shape: BoxShape.circle,
        border: Border.all(color: context.palette.line),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: context.palette.ink,
          fontSize: radius * 0.78,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: t.bodySmall
                  ?.copyWith(color: context.palette.muted, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            value,
            style: t.titleMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: t.titleMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.onCall, required this.onWhatsApp});
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: context.palette.canvas,
        border: Border(top: BorderSide(color: context.palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BarButton(
              label: 'Call',
              icon: Icons.phone_outlined,
              onPressed: onCall,
              background: context.palette.surfaceAlt,
              foreground: context.palette.ink,
              borderColor: context.palette.line,
              semanticsLabel: 'Call provider',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _BarButton(
              label: 'WhatsApp',
              icon: Icons.chat_outlined,
              onPressed: onWhatsApp,
              background: _whatsapp,
              foreground: Colors.white,
              semanticsLabel: 'WhatsApp provider',
            ),
          ),
        ],
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.background,
    required this.foreground,
    this.borderColor,
    required this.semanticsLabel,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border:
                  borderColor == null ? null : Border.all(color: borderColor!),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: foreground),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
