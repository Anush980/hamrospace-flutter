import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/features/booking/data/models/booking_model.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

void main() {
  test('createToJson serializes isThirdPartyListing and contactInfo', () {
    final json = ListingModel.createToJson(
      const ListingCreateParams(
        title: '1BHK near Traffic Chowk',
        description: 'Spacious flat',
        rent: 12000,
        address: 'Traffic Chowk, Biratnagar',
        latitude: 26.4558,
        longitude: 87.2762,
        pricingType: PricingType.perMonth,
        propertyType: PropertyType.flat,
        roomType: RoomType.entirePlace,
        bookingMode: BookingMode.request,
        isThirdPartyListing: true,
        contactInfo: ListingContactInfo(
          name: 'Ramesh Karki',
          phoneNumber: '+977-9800000001',
          whatsappNumber: '+977-9800000009',
        ),
      ),
    );

    expect(json['bookingMode'], 'REQUEST');
    expect(json['isThirdPartyListing'], true);
    expect(json['contactInfo'], {
      'name': 'Ramesh Karki',
      'phoneNumber': '+977-9800000001',
      'whatsappNumber': '+977-9800000009',
    });
  });

  test('createToJson omits empty contactInfo and optional whatsappNumber', () {
    final withEmptyContact = ListingModel.createToJson(
      const ListingCreateParams(
        title: 'Room',
        description: 'Nice room',
        rent: 5000,
        address: 'Biratnagar',
        latitude: 26.45,
        longitude: 87.27,
        pricingType: PricingType.perMonth,
        propertyType: PropertyType.room,
        roomType: RoomType.privateRoom,
        isThirdPartyListing: false,
        contactInfo: ListingContactInfo(name: '  ', phoneNumber: ''),
      ),
    );
    expect(withEmptyContact['isThirdPartyListing'], false);
    expect(withEmptyContact.containsKey('contactInfo'), false);

    final withoutWhatsapp = ListingModel.createToJson(
      const ListingCreateParams(
        title: 'Room',
        description: 'Nice room',
        rent: 5000,
        address: 'Biratnagar',
        latitude: 26.45,
        longitude: 87.27,
        pricingType: PricingType.perMonth,
        propertyType: PropertyType.room,
        roomType: RoomType.privateRoom,
        isThirdPartyListing: true,
        contactInfo: ListingContactInfo(
          name: 'Ramesh Karki',
          phoneNumber: '+977-9800000001',
          whatsappNumber: '   ',
        ),
      ),
    );
    expect(withoutWhatsapp['contactInfo'], {
      'name': 'Ramesh Karki',
      'phoneNumber': '+977-9800000001',
    });
  });

  test('updateToJson omits third-party fields when null and includes when set',
      () {
    final partial = ListingModel.updateToJson(
      const ListingUpdateParams(title: 'Updated title'),
    );
    expect(partial.containsKey('isThirdPartyListing'), false);
    expect(partial.containsKey('contactInfo'), false);

    final withContact = ListingModel.updateToJson(
      const ListingUpdateParams(
        isThirdPartyListing: true,
        contactInfo: ListingContactInfo(
          name: 'Ramesh Karki',
          phoneNumber: '+977-9800000001',
        ),
      ),
    );
    expect(withContact['isThirdPartyListing'], true);
    expect(withContact['contactInfo'], {
      'name': 'Ramesh Karki',
      'phoneNumber': '+977-9800000001',
    });
  });

  test('detailFromJson parses submissionSource / contactInfo when present', () {
    final detail = ListingModel.detailFromJson({
      'id': 'l-1',
      'title': 'Flat',
      'description': 'Desc',
      'rent': 12000,
      'address': 'Biratnagar',
      'latitude': 26.45,
      'longitude': 87.27,
      'status': 'ACTIVE',
      'pricingType': 'PER_MONTH',
      'propertyType': 'FLAT',
      'roomType': 'ENTIRE_PLACE',
      'bookingMode': 'REQUEST',
      'submissionSource': 'SCOUT_SUBMITTED',
      'name': 'Ramesh Karki',
      'phoneNumber': '+977-9800000001',
      'whatsappNumber': '+977-9800000009',
    });

    expect(detail.isThirdPartyListing, true);
    expect(detail.contactInfo?.name, 'Ramesh Karki');
    expect(detail.contactInfo?.phoneNumber, '+977-9800000001');
    expect(detail.contactInfo?.whatsappNumber, '+977-9800000009');
  });

  test('Validators.phone mirrors backend ContactInfoRequest rules', () {
    expect(Validators.phone('', required: true), isNotNull);
    expect(Validators.phone('', required: false), isNull);
    expect(Validators.phone('12345', required: true), isNotNull);
    expect(Validators.phone('abc12345', required: true), isNotNull);
    expect(Validators.phone('+977-9800000001', required: true), isNull);
    expect(Validators.phone('9800000001', required: true), isNull);
  });

  test('BookingModel.detailFromJson parses optional ownerWhatsapp', () {
    final detail = BookingModel.detailFromJson({
      'id': 'b-1',
      'listingId': 'l-1',
      'listingTitle': '1BHK',
      'guestId': 'g-1',
      'status': 'CONFIRMED',
      'bookingFeeStatus': 'NOT_REQUIRED',
      'ownerName': 'Ramesh Karki',
      'ownerPhone': '+977-9800000001',
      'ownerWhatsapp': '+977-9800000009',
    });

    expect(detail.ownerWhatsapp, '+977-9800000009');
  });
}
