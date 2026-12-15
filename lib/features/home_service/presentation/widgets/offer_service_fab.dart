import 'package:flutter/material.dart';

/// Primary CTA used on the home-services screens.
class OfferServiceFab extends StatelessWidget {
  const OfferServiceFab({
    super.key,
    required this.heroTag,
    required this.onPressed,
  });

  final Object heroTag;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: heroTag,
      onPressed: onPressed,
      tooltip: 'Offer your service',
      backgroundColor: const Color(0xFF1F3A5F),
      foregroundColor: Colors.white,
      elevation: 4,
      focusElevation: 6,
      hoverElevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text(
        'Offer service',
        style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
      ),
    );
  }
}
