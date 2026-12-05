import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/recommendation/data/models/recommendation_model.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';

void main() {
  test('recommendation mode values match the backend contract', () {
    expect(RecommendationMode.bestMatch.apiValue, 'best_match');
    expect(RecommendationMode.nearest.apiValue, 'nearest');
  });

  test('parses a nested recommended listing and keeps distance', () {
    final item = RecommendationModel.fromJson({
      'listing': {
        'id': 'listing-1',
        'title': 'Premium Apartment',
        'rent': 45000.0,
        'pricingType': 'PER_MONTH',
        'address': 'Lazimpat, Kathmandu',
        'area': 'Lazimpat, Kathmandu',
        'propertyType': 'APARTMENT',
        'roomType': 'ENTIRE_PLACE',
        'verified': true,
        'available': true,
        'active': true,
        'averageRating': 4.9,
        'reviewCount': 34,
        'coverImageUrl': 'https://example.com/cover.jpg',
      },
      'score': 0.93,
      'distanceKm': 1.7,
      'breakdown': {'total': 0.93},
    });

    expect(item.id, 'listing-1');
    expect(item.title, 'Premium Apartment');
    expect(item.rent, 45000.0);
    expect(item.area, 'Lazimpat, Kathmandu');
    expect(item.verified, isTrue);
    expect(item.averageRating, 4.9);
    expect(item.distanceKm, 1.7);
  });

  test('parses the recommendation page envelope', () {
    final page = PageResult.fromJson({
      'content': [
        {
          'listing': {
            'id': 'listing-1',
            'title': 'One',
            'rent': 1000,
            'pricingType': 'PER_MONTH',
            'address': 'A',
            'propertyType': 'ROOM',
            'roomType': 'ENTIRE_PLACE',
          },
          'score': null,
          'distanceKm': null,
        },
      ],
      'page': 0,
      'size': 10,
      'totalElements': 1,
      'totalPages': 1,
      'hasNext': false,
      'hasPrevious': false,
    }, RecommendationModel.fromJson);

    expect(page.items, hasLength(1));
    expect(page.items.single.id, 'listing-1');
    expect(page.items.single.distanceKm, isNull);
    expect(page.hasNext, isFalse);
  });
}
