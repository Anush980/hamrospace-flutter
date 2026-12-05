import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';

void main() {
  test('listing images keep the storage key used for gallery sync', () {
    final image = ListingModel.imageFromJson({
      'id': 'image-1',
      'objectKey': 'listings/listing-1/photo.jpg',
      'publicUrl': 'https://cdn.example.com/listings/listing-1/photo.jpg',
      'displayOrder': 0,
    });

    expect(image.objectKey, 'listings/listing-1/photo.jpg');
    expect(
      image.imageUrl,
      'https://cdn.example.com/listings/listing-1/photo.jpg',
    );
  });

  test('seed images use their absolute object key as the URL', () {
    const url = 'https://images.example.com/seed/room.jpg';
    final image = ListingModel.imageFromJson({
      'id': 'image-2',
      'objectKey': url,
      'publicUrl': null,
      'displayOrder': 1,
    });

    expect(image.objectKey, url);
    expect(image.imageUrl, url);
  });
}
