import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';

class ListingSummary {
  const ListingSummary({
    required this.id,
    required this.title,
    required this.rent,
    required this.pricingType,
    required this.propertyType,
    required this.roomType,
    required this.address,
    this.slug,
    this.tagline,
    this.verified = false,
    this.available = true,
    this.active = true,
    this.averageRating,
    this.reviewCount = 0,
    this.coverImageUrl,
    this.rejectionReason,
    this.latitude,
    this.longitude,
    this.area,
    this.distanceKm,
    this.bookingMode,
    this.negotiable = false,
    this.listingType,
    this.purpose = ListingPurpose.forRent,
    this.specifications = const [],
    this.idempotencyKey,
  });

  final String id;
  final String title;
  final String? slug;
  final String? tagline;
  final num rent;
  final PricingType pricingType;
  final String address;

  /// Not returned by the backend's summary yet; filled when converting from a detail.
  final double? latitude;
  final double? longitude;

  /// Public area label from the host (shown instead of the street).
  final String? area;

  /// Distance from the requested point, when returned by the recommendation API.
  final double? distanceKm;
  final BookingMode? bookingMode;
  final bool negotiable;

  /// Metadata-backed type and purpose (new listing contract).
  final ListingTypeInfo? listingType;
  final ListingPurpose purpose;
  final List<ResolvedSpecification> specifications;
  final String? idempotencyKey;

  /// Legacy display fallbacks derived from [listingType] / [specifications]
  /// when the backend does not send them.
  final PropertyType propertyType;
  final RoomType roomType;

  String get typeLabel => listingType?.name ?? propertyType.label;
  bool get isForSale => purpose == ListingPurpose.forSale;

  ResolvedSpecification? spec(String code) {
    for (final s in specifications) {
      if (s.code == code) return s;
    }
    return null;
  }

  final bool verified;
  final bool available;

  /// False when the host has paused the listing (hidden from public search).
  final bool active;
  final double? averageRating;
  final int reviewCount;
  final String? coverImageUrl;
  final String? rejectionReason;
}

class ListingImage {
  const ListingImage({
    required this.id,
    required this.imageUrl,
    this.objectKey,
    this.altText,
    this.primary = false,
    this.displayOrder = 0,
  });
  final String id;
  final String imageUrl;

  /// Storage key used when re-syncing the gallery. May be a full URL for seed data.
  final String? objectKey;
  final String? altText;
  final bool primary;
  final int displayOrder;
}

class ListingHost {
  const ListingHost(
      {required this.userId,
      required this.email,
      this.fullName,
      this.profileImageUrl});
  final String userId;
  final String email;
  final String? fullName;
  final String? profileImageUrl;
}

class ListingContactInfo {
  const ListingContactInfo({
    this.name,
    this.phoneNumber,
    this.whatsappNumber,
  });

  final String? name;
  final String? phoneNumber;
  final String? whatsappNumber;

  bool get isEmpty =>
      (name == null || name!.trim().isEmpty) &&
      (phoneNumber == null || phoneNumber!.trim().isEmpty) &&
      (whatsappNumber == null || whatsappNumber!.trim().isEmpty);
}

class ListingDetail {
  const ListingDetail({
    required this.id,
    required this.title,
    required this.description,
    required this.rent,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.pricingType,
    required this.propertyType,
    required this.roomType,
    this.slug,
    this.tagline,
    this.deposit,
    this.verified = false,
    this.maxGuests,
    this.bedrooms,
    this.beds,
    this.bathrooms,
    this.areaSqFt,
    this.availableFrom,
    this.minStayMonths,
    this.available = true,
    this.active = true,
    this.averageRating,
    this.reviewCount = 0,
    this.houseRules = const [],
    this.images = const [],
    this.coverImageUrl,
    this.amenities = const [],
    this.host,
    this.createdAt,
    this.updatedAt,
    this.rejectionReason,
    this.area,
    this.bookingMode,
    this.negotiable = false,
    this.isThirdPartyListing,
    this.contactInfo,
    this.listingType,
    this.purpose = ListingPurpose.forRent,
    this.specifications = const [],
    this.idempotencyKey,
  });

  final String id;
  final String title;
  final String? slug;
  final String description;
  final String? tagline;
  final num rent;
  final num? deposit;
  final String address;
  final double latitude;
  final double longitude;
  final ListingStatus status;
  final PricingType pricingType;
  final bool verified;
  final int? maxGuests;
  final int? bedrooms;
  final int? beds;
  final double? bathrooms;
  final int? areaSqFt;
  final PropertyType propertyType;
  final RoomType roomType;
  final DateTime? availableFrom;
  final int? minStayMonths;
  final bool available;

  /// False when the host has paused the listing (hidden from public search).
  final bool active;
  final double? averageRating;
  final int reviewCount;
  final List<String> houseRules;
  final List<ListingImage> images;
  final String? coverImageUrl;
  final List<Amenity> amenities;
  final ListingHost? host;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? rejectionReason;
  final String? area;
  final BookingMode? bookingMode;
  final bool negotiable;
  final bool? isThirdPartyListing;
  final ListingContactInfo? contactInfo;

  /// Metadata-backed type and purpose (new listing contract).
  final ListingTypeInfo? listingType;
  final ListingPurpose purpose;
  final List<ResolvedSpecification> specifications;
  final String? idempotencyKey;

  String get typeLabel => listingType?.name ?? propertyType.label;
  bool get isForSale => purpose == ListingPurpose.forSale;
  bool get isInquiryOnly => bookingMode == BookingMode.inquiry;

  ResolvedSpecification? spec(String code) {
    for (final s in specifications) {
      if (s.code == code) return s;
    }
    return null;
  }

  /// False when the backend sent no coordinates (they arrive as 0,0, which is open ocean on a map).
  bool get hasLocation => latitude.abs() > 0.0001 || longitude.abs() > 0.0001;

  /// Whether guests can currently book or request this listing.
  bool get isBookable => available && active && status == ListingStatus.active;
}

class ListingFilter {
  const ListingFilter({
    this.keyword,
    this.minPrice,
    this.maxPrice,
    this.latitude,
    this.longitude,
    this.radiusKm,
    this.propertyType,
    this.address,
    this.verifiedOnly,
    this.amenityIds = const [],
    this.listingTypeId,
    this.purpose,
    this.bookingMode,
    this.area,
  });

  static const empty = ListingFilter();
  static const _unset = Object();

  final String? keyword;
  final num? minPrice;
  final num? maxPrice;
  final double? latitude;
  final double? longitude;
  final double? radiusKm;
  final PropertyType? propertyType;
  final String? address;
  final bool? verifiedOnly;
  final List<String> amenityIds;
  final String? listingTypeId;
  final ListingPurpose? purpose;
  final BookingMode? bookingMode;
  final String? area;

  /// Pass `null` explicitly to clear a field; omit it to keep the current value.
  ListingFilter copyWith({
    Object? keyword = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    Object? latitude = _unset,
    Object? longitude = _unset,
    Object? radiusKm = _unset,
    Object? propertyType = _unset,
    Object? address = _unset,
    Object? verifiedOnly = _unset,
    List<String>? amenityIds,
    Object? listingTypeId = _unset,
    Object? purpose = _unset,
    Object? bookingMode = _unset,
    Object? area = _unset,
  }) {
    T? pick<T>(Object? v, T? current) =>
        identical(v, _unset) ? current : v as T?;
    return ListingFilter(
      keyword: pick<String>(keyword, this.keyword),
      minPrice: pick<num>(minPrice, this.minPrice),
      maxPrice: pick<num>(maxPrice, this.maxPrice),
      latitude: pick<double>(latitude, this.latitude),
      longitude: pick<double>(longitude, this.longitude),
      radiusKm: pick<double>(radiusKm, this.radiusKm),
      propertyType: pick<PropertyType>(propertyType, this.propertyType),
      address: pick<String>(address, this.address),
      verifiedOnly: pick<bool>(verifiedOnly, this.verifiedOnly),
      amenityIds: amenityIds ?? this.amenityIds,
      listingTypeId: pick<String>(listingTypeId, this.listingTypeId),
      purpose: pick<ListingPurpose>(purpose, this.purpose),
      bookingMode: pick<BookingMode>(bookingMode, this.bookingMode),
      area: pick<String>(area, this.area),
    );
  }
}

/// POST /listings/create
class ListingCreateParams {
  const ListingCreateParams({
    required this.title,
    required this.description,
    required this.rent,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.pricingType,
    this.propertyType,
    this.roomType,
    this.listingTypeId,
    this.purpose,
    this.specifications = const {},
    this.tagline,
    this.deposit,
    this.maxGuests,
    this.bedrooms,
    this.beds,
    this.bathrooms,
    this.areaSqFt,
    this.availableFrom,
    this.minStayMonths,
    this.houseRules = const [],
    this.amenityIds = const [],
    this.area,
    this.bookingMode,
    this.negotiable,
    this.isThirdPartyListing,
    this.contactInfo,
    this.idempotencyKey,
  });

  final String title;
  final String description;
  final String? tagline;
  final num rent;
  final num? deposit;
  final String address;
  final double latitude;
  final double longitude;
  final PricingType pricingType;

  /// Legacy values kept for call-site compatibility; the API now uses metadata.
  final PropertyType? propertyType;
  final RoomType? roomType;
  final String? listingTypeId;
  final ListingPurpose? purpose;
  final Map<String, dynamic> specifications;
  final int? maxGuests;
  final int? bedrooms;
  final int? beds;
  final double? bathrooms;
  final int? areaSqFt;
  final DateTime? availableFrom;
  final int? minStayMonths;
  final List<String> houseRules;
  final List<String> amenityIds;
  final String? area; // max 150 chars
  final BookingMode? bookingMode;
  final bool? negotiable;
  final bool? isThirdPartyListing;
  final ListingContactInfo? contactInfo;
  final String? idempotencyKey;
}

/// PATCH /listings/{id}: only non-null fields are sent.
class ListingUpdateParams {
  const ListingUpdateParams({
    this.title,
    this.description,
    this.tagline,
    this.rent,
    this.deposit,
    this.address,
    this.latitude,
    this.longitude,
    this.pricingType,
    this.available,
    this.maxGuests,
    this.bedrooms,
    this.beds,
    this.bathrooms,
    this.areaSqFt,
    this.propertyType,
    this.roomType,
    this.listingTypeId,
    this.purpose,
    this.specifications,
    this.availableFrom,
    this.minStayMonths,
    this.houseRules,
    this.amenityIds,
    this.area,
    this.bookingMode,
    this.negotiable,
    this.isThirdPartyListing,
    this.contactInfo,
  });

  final String? title;
  final String? description;
  final String? tagline;
  final num? rent;
  final num? deposit;
  final String? address;
  final double? latitude;
  final double? longitude;
  final PricingType? pricingType;
  final bool? available;
  final int? maxGuests;
  final int? bedrooms;
  final int? beds;
  final double? bathrooms;
  final int? areaSqFt;
  final PropertyType? propertyType;
  final RoomType? roomType;
  final String? listingTypeId;
  final ListingPurpose? purpose;
  final Map<String, dynamic>? specifications;
  final DateTime? availableFrom;
  final int? minStayMonths;
  final List<String>? houseRules;
  final List<String>? amenityIds;
  final String? area;
  final BookingMode? bookingMode;
  final bool? negotiable;
  final bool? isThirdPartyListing;
  final ListingContactInfo? contactInfo;
}

extension ListingDetailSummary on ListingDetail {
  ListingSummary toSummary() => ListingSummary(
        id: id,
        title: title,
        slug: slug,
        tagline: tagline,
        rent: rent,
        pricingType: pricingType,
        address: address,
        propertyType: propertyType,
        roomType: roomType,
        verified: verified,
        available: available,
        active: active,
        averageRating: averageRating,
        reviewCount: reviewCount,
        rejectionReason: rejectionReason,
        area: area,
        latitude: latitude,
        longitude: longitude,
        bookingMode: bookingMode,
        negotiable: negotiable,
        listingType: listingType,
        purpose: purpose,
        specifications: specifications,
        coverImageUrl: (coverImageUrl != null && coverImageUrl!.isNotEmpty)
            ? coverImageUrl
            : (images.isEmpty ? null : images.first.imageUrl),
      );
}

extension ListingSummaryArea on ListingSummary {
  /// What guests may see: the host's area label, else the address without its street.
  String get displayArea => (area != null && area!.trim().isNotEmpty)
      ? area!.trim()
      : publicArea(address);
}

extension ListingDetailArea on ListingDetail {
  String get displayArea => (area != null && area!.trim().isNotEmpty)
      ? area!.trim()
      : publicArea(address);
}
