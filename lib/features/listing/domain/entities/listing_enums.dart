import 'package:hamrospace/core/utils/enum_codec.dart';

enum PropertyType { apartment, flat, room, hostel, house, land, shutter, warehouse, building, other }

enum RoomType { entirePlace, privateRoom, sharedRoom }

enum PricingType {
  perNight,
  perDay,
  perMonth,
  perWeek,
  perHalfYear,
  perYear,
  total,
  perAana,
  perRopani,
  perKattha,
  perSqft,
}

enum ListingStatus { active, pending, rented, sold, rejected }

enum BookingMode { direct, request, inquiry }

enum ListingPurpose { forRent, forSale }

enum SpecInputType { number, text, select }

extension PropertyTypeLabel on PropertyType {
  String get label => switch (this) {
        PropertyType.apartment => 'Apartment',
        PropertyType.flat => 'Flat',
        PropertyType.room => 'Room',
        PropertyType.hostel => 'Hostel',
        PropertyType.house => 'House',
        PropertyType.land => 'Land',
        PropertyType.shutter => 'Shutter',
        PropertyType.warehouse => 'Warehouse',
        PropertyType.building => 'Building',
        PropertyType.other => 'Other',
      };

  static PropertyType? fromCode(String? code) {
    if (code == null) return null;
    for (final value in PropertyType.values) {
      if (enumToApi(value) == code.toUpperCase()) return value;
    }
    return null;
  }
}

extension RoomTypeLabel on RoomType {
  String get label => switch (this) {
        RoomType.entirePlace => 'Entire place',
        RoomType.privateRoom => 'Private room',
        RoomType.sharedRoom => 'Shared room',
      };

  static RoomType? fromCode(Object? value) {
    if (value is String) {
      for (final room in RoomType.values) {
        if (enumToApi(room) == value.toUpperCase()) return room;
      }
    }
    return null;
  }
}

extension PricingTypeLabel on PricingType {
  /// "/ month" style suffix used under the price.
  String get unit => switch (this) {
        PricingType.perNight => '/ night',
        PricingType.perDay => '/ day',
        PricingType.perWeek => '/ week',
        PricingType.perMonth => '/ month',
        PricingType.perHalfYear => '/ 6 months',
        PricingType.perYear => '/ year',
        PricingType.total => 'total',
        PricingType.perAana => '/ aana',
        PricingType.perRopani => '/ ropani',
        PricingType.perKattha => '/ kattha',
        PricingType.perSqft => '/ sq. ft.',
      };
}

extension ListingStatusLabel on ListingStatus {
  String get label => switch (this) {
        ListingStatus.active => 'Active',
        ListingStatus.pending => 'In review',
        ListingStatus.rented => 'Rented',
        ListingStatus.sold => 'Sold',
        ListingStatus.rejected => 'Rejected',
      };
}

extension ListingPurposeLabel on ListingPurpose {
  String get label => switch (this) {
        ListingPurpose.forRent => 'For rent',
        ListingPurpose.forSale => 'For sale',
      };
}

extension BookingModeLabel on BookingMode {
  String get label => switch (this) {
        BookingMode.direct => 'Direct booking',
        BookingMode.request => 'Booking request',
        BookingMode.inquiry => 'Ask / visit',
      };
}

extension SpecInputTypeLabel on SpecInputType {
  String get label => switch (this) {
        SpecInputType.number => 'Number',
        SpecInputType.text => 'Text',
        SpecInputType.select => 'Choice',
      };
}
