enum PropertyType { apartment, flat, room, house, shutter }

enum RoomType { entirePlace, privateRoom, sharedRoom }

enum PricingType { perNight, perWeek, perMonth, perHalfYear, perYear }

enum ListingStatus { active, pending, rented, rejected }

enum BookingMode { direct, request }

extension PropertyTypeLabel on PropertyType {
  String get label => switch (this) {
        PropertyType.apartment => 'Apartment',
        PropertyType.flat => 'Flat',
        PropertyType.room => 'Room',
        PropertyType.house => 'House',
        PropertyType.shutter => 'Shutter',
      };
}

extension RoomTypeLabel on RoomType {
  String get label => switch (this) {
        RoomType.entirePlace => 'Entire place',
        RoomType.privateRoom => 'Private room',
        RoomType.sharedRoom => 'Shared room',
      };
}

extension PricingTypeLabel on PricingType {
  /// "/ month" style suffix used under the price.
  String get unit => switch (this) {
        PricingType.perNight => '/ night',
        PricingType.perWeek => '/ week',
        PricingType.perMonth => '/ month',
        PricingType.perHalfYear => '/ 6 months',
        PricingType.perYear => '/ year',
      };
}

extension ListingStatusLabel on ListingStatus {
  String get label => switch (this) {
        ListingStatus.active => 'Active',
        ListingStatus.pending => 'In review',
        ListingStatus.rented => 'Rented',
        ListingStatus.rejected => 'Rejected',
      };
}
