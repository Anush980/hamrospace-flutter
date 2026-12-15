import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/media_url.dart';

/// Provider photo with an initial-letter fallback when no image is available.
class ProviderAvatar extends StatelessWidget {
  const ProviderAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 24,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final raw = photoUrl?.trim() ?? '';
    final url = raw.isEmpty ? null : resolveMediaUrl(raw);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    Widget fallback() => Center(
          child: Text(
            initial,
            style: TextStyle(
              color: p.ink,
              fontSize: radius * 0.78,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

    return Container(
      width: radius * 2,
      height: radius * 2,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        shape: BoxShape.circle,
        border: Border.all(color: p.line),
      ),
      child: url == null
          ? fallback()
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, __) => fallback(),
              errorWidget: (_, __, ___) => fallback(),
            ),
    );
  }
}
