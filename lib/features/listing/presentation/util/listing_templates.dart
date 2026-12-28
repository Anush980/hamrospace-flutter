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
          tagline: 'Bright, practical and easy to settle into',
          description: 'A bright flat available for rent in $nearby, with easy access to transport, shops and daily essentials.\n\n'
              'A practical home for a small family or working professionals. '
              'Contact me to arrange a visit.',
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
          tagline: 'Comfortable living in a convenient location',
          description: 'A comfortable apartment available for rent in $nearby. '
              'Conveniently located near transport, shops and daily essentials.\n\n'
              'Ideal for a family or working professionals looking for a well-connected home. '
              'Contact me to arrange a visit.',
          bedrooms: 2,
          beds: 2,
          bathrooms: 1,
          guests: 4,
          minStayMonths: 6,
          rentSuggestions: const [20000, 25000, 30000, 40000],
        );
      case PropertyType.house:
        return ListingTemplate(
          title: title,
          tagline: 'Space, privacy and a good neighbourhood',
          description: 'A spacious house available for rent in $nearby. '
              'Located in a convenient neighbourhood close to transport, schools and daily essentials.\n\n'
              'Suitable for a family looking for space and privacy. '
              'Contact me to arrange a visit.',
          bedrooms: 3,
          beds: 3,
          bathrooms: 2,
          guests: 6,
          minStayMonths: 6,
          rentSuggestions: const [30000, 40000, 50000, 70000],
        );
      case PropertyType.hostel:
        return ListingTemplate(
          title: title,
          tagline: 'Affordable stay with essentials covered',
          description: 'A hostel space available in $nearby. Convenient for students and working professionals.\n\nContact me for details and a visit.',
          bedrooms: 1,
          beds: 1,
          bathrooms: 1,
          guests: 1,
          minStayMonths: 1,
          rentSuggestions: const [5000, 7000, 9000, 12000],
        );
      case PropertyType.land:
        return ListingTemplate(
          title: title,
          tagline: 'Land in a promising location',
          description: 'Land available in $nearby. Contact me for details, road access, and a site visit.',
          bedrooms: 0,
          beds: 0,
          bathrooms: 0,
          guests: 0,
          minStayMonths: 0,
          rentSuggestions: const [1000000, 2500000, 5000000, 10000000],
        );
      case PropertyType.shutter:
        return ListingTemplate(
          title: title,
          tagline: 'Visible, accessible and ready for business',
          description: 'A shop shutter available for rent in $nearby, in a visible and easy-to-reach location.\n\n'
              'Suitable for retail, office or a small service business. '
              'Contact me to arrange a visit.',
          bedrooms: 0,
          beds: 0,
          bathrooms: 0,
          guests: 0,
          minStayMonths: 6,
          rentSuggestions: const [10000, 15000, 20000, 30000],
        );
      case PropertyType.warehouse:
        return ListingTemplate(
          title: title,
          tagline: 'Practical storage with easy access',
          description: 'A warehouse/storage space available in $nearby. Suitable for storage or small operations.\n\nContact me for details and a visit.',
          bedrooms: 0,
          beds: 0,
          bathrooms: 0,
          guests: 0,
          minStayMonths: 6,
          rentSuggestions: const [20000, 35000, 50000, 80000],
        );
      case PropertyType.building:
        return ListingTemplate(
          title: title,
          tagline: 'Full building for business or living',
          description: 'A building available in $nearby. Contact me for floor details, access, and a visit.',
          bedrooms: 0,
          beds: 0,
          bathrooms: 0,
          guests: 0,
          minStayMonths: 6,
          rentSuggestions: const [50000, 100000, 200000, 300000],
        );
      case PropertyType.other:
        return ListingTemplate(
          title: title,
          tagline: 'Space that fits your needs',
          description: 'A property available in $nearby. Contact me for details and a visit.',
          bedrooms: 0,
          beds: 0,
          bathrooms: 0,
          guests: 0,
          minStayMonths: 1,
          rentSuggestions: const [10000, 20000, 30000, 50000],
        );
    }
  }
}
