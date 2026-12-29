import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

void main() {
  test('summary parsing works with the trimmed public list shape', () {
    final summary = ListingModel.summaryFromJson({
      'id': 'listing-1',
      'title': 'Sunny room in Patan',
      'slug': 'sunny-room-in-patan',
      'rent': 14500,
      'pricingType': 'PER_MONTH',
      'area': 'Patan, Lalitpur',
      'listingType': {
        'id': 'type-1',
        'code': 'ROOM',
        'name': 'Room',
        'icon': 'bed',
      },
      'purpose': 'FOR_RENT',
      'verified': true,
      'available': true,
      'averageRating': 4.6,
      'reviewCount': 8,
      'coverImageUrl': 'https://cdn.example.com/cover.jpg',
      'negotiable': true,
      'specifications': [
        {
          'code': 'room_type',
          'name': 'Room type',
          'icon': 'bed',
          'value': 'PRIVATE_ROOM',
          'unit': null,
          'highlight': true,
        }
      ],
    });

    expect(summary.title, 'Sunny room in Patan');
    expect(summary.area, 'Patan, Lalitpur');
    expect(summary.typeLabel, 'Room');
    expect(summary.roomType, RoomType.privateRoom);
    expect(summary.verified, isTrue);
    expect(summary.negotiable, isTrue);
    expect(summary.specifications, hasLength(1));
    expect(summary.address, isEmpty);
    expect(summary.idempotencyKey, isNull);
    expect(summary.rejectionReason, isNull);
  });

  test('detail parsing keeps coordinates used by map pins', () {
    final detail = ListingModel.detailFromJson({
      'id': 'listing-1',
      'title': 'Sunny room in Patan',
      'description': 'A bright room',
      'rent': 14500,
      'address': 'Patan, Lalitpur',
      'latitude': 27.6766,
      'longitude': 85.3142,
      'status': 'ACTIVE',
      'pricingType': 'PER_MONTH',
      'propertyType': 'ROOM',
      'roomType': 'PRIVATE_ROOM',
      'purpose': 'FOR_RENT',
    });

    expect(detail.latitude, 27.6766);
    expect(detail.longitude, 85.3142);
    expect(detail.hasLocation, isTrue);
  });
}
