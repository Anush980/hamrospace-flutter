import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// Friendly footer shown once a paginated list has no more items.
class EndOfListFooter extends StatelessWidget {
  const EndOfListFooter({
    super.key,
    required this.onSearch,
    this.actionLabel = 'Search places',
    this.message = 'Search to keep exploring more places.',
  });

  final VoidCallback onSearch;
  final String actionLabel;
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 22, color: p.muted),
          const SizedBox(height: 8),
          Text(
            'You\u2019ve reached the end',
            textAlign: TextAlign.center,
            style: t.titleSmall?.copyWith(color: p.ink),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: Text(actionLabel),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 42),
              side: BorderSide(color: p.inputBorder),
            ),
          ),
        ],
      ),
    );
  }
}
