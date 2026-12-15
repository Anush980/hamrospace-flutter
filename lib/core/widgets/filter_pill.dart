import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// Rounded selectable chip used for quick filters.
/// Selected chips get a small red dot, tint and border so the choice
/// is obvious at a glance (e.g. rent / charged / amenities in Add listing).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.onRemove,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.accent : p.body;
    return Material(
      color: selected ? p.primarySoft : p.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? p.accent : p.inputBorder,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (selected) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 4)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: fg,
                    ),
              ),
            ),
            if (onRemove != null) ...[
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: 'Remove $label',
                child: GestureDetector(
                  onTap: onRemove,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(Icons.close_rounded, size: 14, color: fg),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
