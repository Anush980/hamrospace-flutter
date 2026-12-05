import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/media_url.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.imageUrl, this.size = 64});
  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty ? '?' : words.take(2).map((w) => w[0]).join().toUpperCase();
    final fallback = Container(
      color: p.primarySoft,
      alignment: Alignment.center,
      child: Text(initials,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: p.primarySoftText,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.36,
              )),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: (imageUrl == null || imageUrl!.isEmpty)
            ? fallback
            : CachedNetworkImage(
                imageUrl: resolveMediaUrl(imageUrl!),
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}
