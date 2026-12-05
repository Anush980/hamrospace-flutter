import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// Rounded selectable chip used for quick filters.
class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.primarySoftText : p.ink;
    return Material(
      color: selected ? p.primarySoft : p.surface,
      shape: StadiumBorder(side: BorderSide(color: selected ? p.accent : p.inputBorder)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 4)],
            Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 13, color: fg)),
          ]),
        ),
      ),
    );
  }
}
