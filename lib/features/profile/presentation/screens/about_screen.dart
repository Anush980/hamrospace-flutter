import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About HamroSpace')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Icon(Icons.home_work_outlined, color: scheme.onSurface, size: 34),
            ),
          ),
          const SizedBox(height: 14),
          Text('HamroSpace', style: t.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            'Find spaces to rent. List yours with ease.',
            style: t.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          _Group(children: [
            _RowTile(
              label: 'Terms and conditions',
              onTap: () => context.push(AppRoutes.terms),
            ),
            _RowTile(
              label: 'Privacy policy',
              onTap: () => context.push(AppRoutes.privacy),
            ),
            _RowTile(
              label: 'Contact us',
              onTap: () => context.push(AppRoutes.contactUs),
            ),
            _RowTile(
              label: 'App version',
              trailing: Text('0.1.0', style: t.bodyMedium),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(height: 1, indent: 16, endIndent: 16, color: Theme.of(context).dividerColor),
          ],
        ],
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.label, this.onTap, this.trailing});
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(child: Text(label, style: t.titleSmall)),
            trailing ??
                Icon(Icons.chevron_right_rounded,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55)),
          ],
        ),
      ),
    );
  }
}
