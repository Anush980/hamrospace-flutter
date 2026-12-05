import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

/// Ready-made starting text and sensible defaults, so adding a listing is mostly tapping.
/// Everything here is only a suggestion: the host can edit all of it.
class ListingTemplate {
  const ListingTemplate({
    required this.title,
    required this.tagline,
    required this.description,
    required this.bedrooms,
    required this.beds,
    required this.bathrooms,
    required this.guests,
    required this.minStayMonths,
    required this.rentSuggestions,
  });

  final String title;
  final String tagline;
  final String description;
  final int bedrooms;
  final int beds;
  final int bathrooms;
  final int guests;
  final int minStayMonths;
  final List<int> rentSuggestions;
}

class ListingTemplates {
  const ListingTemplates._();

  static const suggestedRules = [
    'No smoking inside',
    'No loud music after 10 PM',
    'No pets',
    'Visitors allowed until 9 PM',
    'Keep the place clean',
    'Rent due on the 1st of each month',
  ];

  /// First part of the address that reads like an area: "Kamalpokhari" from
  /// "Lal Darbar Marg, Kamalpokhari, Narayan Chour".
  static String? areaOf(String address) {
    final area = publicArea(address).split(',').first.trim();
    return area.isEmpty ? null : area;
  }

  static ListingTemplate of(PropertyType type, RoomType space, {String? area}) {
    final inArea = area == null ? '' : ' in $area';
    final nearby = area ?? 'the neighbourhood';

    final String base;
    if (type == PropertyType.room) {
      base = switch (space) {
        RoomType.entirePlace => 'Room',
        RoomType.privateRoom => 'Private room',
        RoomType.sharedRoom => 'Shared room',
      };
    } else if (type == PropertyType.shutter) {
      base = 'Shop shutter';
    } else {
      final t = type.label.toLowerCase();
      base = switch (space) {
        RoomType.entirePlace => type.label,
        RoomType.privateRoom => 'Private room in a $t',
        RoomType.sharedRoom => 'Shared room in a $t',
      };
    }
    final title = '$base for rent$inArea';

    switch (type) {
      case PropertyType.room:
        return ListingTemplate(
          title: title,
          tagline: 'Clean, comfortable and well connected',
          description: 'A clean and comfortable room available for rent in $nearby. '
              'Close to public transport, shops and daily essentials.\n\n'
              'Suitable for students and working professionals. Water and electricity are available. '
              'Contact me to arrange a visit.',
          bedrooms: 1,
          beds: 1,
          bathrooms: 1,
          guests: space == RoomType.sharedRoom ? 2 : 1,
          minStayMonths: 3,
          rentSuggestions: const [6000, 8000, 10000, 12000],
        );
      case PropertyType.flat:
        return ListingTemplate(
          title: title,
          tagline: 'Bright, spacious flat in a quiet area',
          description: 'A spacious flat available for rent in $nearby. '
              'Well ventilated with good natural light, and easy access to shops, schools and transport.\n\n'
              'Ideal for a small family or working professionals. Visits can be arranged on request.',
          bedrooms: 2,
          beds: 2,
          bathrooms: 1,
          guests: 4,
          minStayMonths: 6,
          rentSuggestions: const [15000, 20000, 25000, 30000],
        );
      case PropertyType.apartment:
        return ListingTemplate(
          title: title,
          tagline: 'Modern apartment, peaceful neighbourhood',
          description: 'A modern apartment available for rent in $nearby. '
              'Bright rooms, good ventilation and a peaceful neighbourhood, close to everyday needs.\n\n'
              'Perfect for families and professionals. Contact me to book a visit.',
          bedrooms: 2,
          beds: 2,
          bathrooms: 2,
          guests: 4,
          minStayMonths: 6,
          rentSuggestions: const [20000, 30000, 40000, 50000],
        );
      case PropertyType.house:
        return ListingTemplate(
          title: title,
          tagline: 'Comfortable family house with space to relax',
          description: 'A comfortable house available for rent in $nearby. '
              'Plenty of space for a family, with easy access to schools, markets and transport.\n\n'
              'Please get in touch to arrange a visit and discuss the details.',
          bedrooms: 3,
          beds: 3,
          bathrooms: 2,
          guests: 6,
          minStayMonths: 12,
          rentSuggestions: const [30000, 45000, 60000, 80000],
        );
      case PropertyType.shutter:
        return ListingTemplate(
          title: title,
          tagline: 'Good footfall, ready to start your business',
          description: 'A shop shutter available for rent in $nearby, in a busy spot with good foot traffic. '
              'Suitable for retail, an office or storage.\n\n'
              'Contact me to see the space and discuss the terms.',
          bedrooms: 0,
          beds: 0,
          bathrooms: 0,
          guests: 0,
          minStayMonths: 12,
          rentSuggestions: const [15000, 25000, 35000, 50000],
        );
    }
  }
}
