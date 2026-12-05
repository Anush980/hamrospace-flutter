import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, ghost }

/// Design-system button with a built-in loading state (disables taps while loading).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppButtonVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final VoidCallback? tap = enabled ? onPressed : null;

    final Widget child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: variant == AppButtonVariant.primary ? Colors.white : null,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    // While loading keep the filled look (not the "disabled" tint).
    switch (variant) {
      case AppButtonVariant.primary:
        return ElevatedButton(
          onPressed: loading ? () {} : tap,
          style: loading
              ? ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                )
              : null,
          child: child,
        );
      case AppButtonVariant.secondary:
        return OutlinedButton(onPressed: tap, child: child);
      case AppButtonVariant.ghost:
        return TextButton(onPressed: tap, child: child);
    }
  }
}
