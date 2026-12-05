import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// Read-only stars, or tappable when [onChanged] is given.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 16, this.onChanged});
  final double rating;
  final double size;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(i),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: onChanged == null ? 0 : 4),
            child: Icon(
              rating >= i
                  ? Icons.star_rounded
                  : (rating >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
              size: size,
              color: rating >= i - 0.5 ? p.star : p.inputBorder,
            ),
          ),
        ),
    ]);
  }
}
