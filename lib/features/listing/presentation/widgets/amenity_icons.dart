import 'package:flutter/material.dart';

/// Picks a Material icon from an amenity's name (or icon key from the backend).
IconData amenityIcon(String name, [String? key]) {
  final s = '${key ?? ''} $name'.toLowerCase();
  bool has(List<String> words) => words.any(s.contains);
  if (has(['wifi', 'wi-fi', 'internet'])) return Icons.wifi_rounded;
  if (has(['park', 'garage'])) return Icons.local_parking_rounded;
  if (has(['water'])) return Icons.water_drop_outlined;
  if (has(['secur', 'cctv', 'guard'])) return Icons.shield_outlined;
  if (has(['kitchen', 'cook'])) return Icons.kitchen_rounded;
  if (has(['balcon', 'terrace', 'roof'])) return Icons.deck_rounded;
  if (has(['ac', 'air con', 'cooling'])) return Icons.ac_unit_rounded;
  if (has(['heat', 'geyser', 'hot'])) return Icons.hot_tub_outlined;
  if (has(['tv', 'television'])) return Icons.tv_rounded;
  if (has(['laundry', 'washing'])) return Icons.local_laundry_service_outlined;
  if (has(['lift', 'elevator'])) return Icons.elevator_outlined;
  if (has(['furnish'])) return Icons.chair_outlined;
  if (has(['pet'])) return Icons.pets_rounded;
  if (has(['gym'])) return Icons.fitness_center_rounded;
  if (has(['garden', 'lawn'])) return Icons.yard_outlined;
  if (has(['power', 'backup', 'inverter', 'electric'])) return Icons.bolt_rounded;
  return Icons.check_circle_outline_rounded;
}
