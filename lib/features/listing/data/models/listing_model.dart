import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/amenity/data/models/amenity_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

class ListingModel {
  const ListingModel._();

  static ListingSummary summaryFromJson(Object? raw) {
    final j = asJson(raw);
    return ListingSummary(
      id: '${j['id']}',
      title: '${j['title'] ?? ''}',
      slug: j['slug'] as String?,
      tagline: j['tagline'] as String?,
      rent: asDouble(j['rent']) ?? 0,
      pricingType: enumFromApi(PricingType.values, j['pricingType'],
          fallback: PricingType.perMonth),
      address: '${j['address'] ?? ''}',
      propertyType: enumFromApi(PropertyType.values, j['propertyType'],
          fallback: PropertyType.room),
      roomType: enumFromApi(RoomType.values, j['roomType'],
          fallback: RoomType.entirePlace),
      verified: j['verified'] == true,
      available: j['available'] != false,
      active: j['active'] != false,
      averageRating: asDouble(j['averageRating']),
      reviewCount: asInt(j['reviewCount']) ?? 0,
      coverImageUrl: j['coverImageUrl'] as String?,
      rejectionReason: j['rejectionReason'] as String?,
      area: j['area'] as String?,
      latitude: asDouble(j['latitude']),
      longitude: asDouble(j['longitude']),
      bookingMode: enumFromApiOrNull(BookingMode.values, j['bookingMode']),
      negotiable: j['negotiable'] == true,
    );
  }

  static ListingImage imageFromJson(Json j) => _image(j);

  static ListingImage _image(Json j) {
    // The gallery can carry the URL in any of these:
    //  - publicUrl: resolved storage URL (may be null when storage isn't configured)
    //  - objectKey: storage key; seed/demo data stores a full external URL here
    //  - imageUrl: older responses
    String? clean(Object? v) {
      final s = v is String ? v.trim() : '';
      return s.isEmpty ? null : s;
    }

    final objectKey = clean(j['objectKey']);
    final publicUrl = clean(j['publicUrl']);
    final legacyUrl = clean(j['imageUrl']);
    final isAbsoluteKey = objectKey != null &&
        (objectKey.startsWith('http://') || objectKey.startsWith('https://'));
    // Seed/demo data puts a full external URL in objectKey; never prefix those.
    final url =
        isAbsoluteKey ? objectKey : (publicUrl ?? objectKey ?? legacyUrl ?? '');
    return ListingImage(
      id: '${j['id']}',
      imageUrl: url,
      objectKey: objectKey,
      altText: j['altText'] as String?,
      primary: j['primary'] == true,
      displayOrder: asInt(j['displayOrder']) ?? 0,
    );
  }

  static ListingHost _host(Json j) => ListingHost(
        userId: '${j['userId']}',
        email: '${j['email'] ?? ''}',
        fullName: j['fullName'] as String?,
        profileImageUrl: j['profileImageUrl'] as String?,
      );

  static ListingDetail detailFromJson(Object? raw) {
    final j = asJson(raw);
    final images = asList(j['images'], _image)
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    final cover = (j['coverImageUrl'] as String?)?.trim();
    return ListingDetail(
      id: '${j['id']}',
      title: '${j['title'] ?? ''}',
      slug: j['slug'] as String?,
      description: '${j['description'] ?? ''}',
      tagline: j['tagline'] as String?,
      rent: asDouble(j['rent']) ?? 0,
      deposit: asDouble(j['deposit']),
      address: '${j['address'] ?? ''}',
      latitude: asDouble(j['latitude']) ?? 0,
      longitude: asDouble(j['longitude']) ?? 0,
      status: enumFromApi(ListingStatus.values, j['status'],
          fallback: ListingStatus.pending),
      pricingType: enumFromApi(PricingType.values, j['pricingType'],
          fallback: PricingType.perMonth),
      verified: j['verified'] == true,
      maxGuests: asInt(j['maxGuests']),
      bedrooms: asInt(j['bedrooms']),
      beds: asInt(j['beds']),
      bathrooms: asDouble(j['bathrooms']),
      areaSqFt: asInt(j['areaSqFt']),
      propertyType: enumFromApi(PropertyType.values, j['propertyType'],
          fallback: PropertyType.room),
      roomType: enumFromApi(RoomType.values, j['roomType'],
          fallback: RoomType.entirePlace),
      availableFrom: asDate(j['availableFrom']),
      minStayMonths: asInt(j['minStayMonths']),
      available: j['available'] != false,
      active: j['active'] != false,
      averageRating: asDouble(j['averageRating']),
      reviewCount: asInt(j['reviewCount']) ?? 0,
      houseRules: asStringList(j['houseRules']),
      area: j['area'] as String?,
      // The detail response often has coverImageUrl=null; fall back to the first gallery image.
      coverImageUrl: (cover != null && cover.isNotEmpty)
          ? cover
          : (images.isEmpty ? null : images.first.imageUrl),
      images: images,
      amenities: asList(j['amenities'], AmenityModel.fromJson),
      host: j['host'] is Map ? _host(asJson(j['host'])) : null,
      createdAt: asDate(j['createdAt']),
      updatedAt: asDate(j['updatedAt']),
      rejectionReason: j['rejectionReason'] as String?,
      bookingMode: enumFromApiOrNull(BookingMode.values, j['bookingMode']),
      negotiable: j['negotiable'] == true,
      isThirdPartyListing: _parseThirdParty(j),
      contactInfo: _parseContactInfo(j),
    );
  }

  static bool? _parseThirdParty(Json j) {
    if (j['isThirdPartyListing'] is bool) {
      return j['isThirdPartyListing'] as bool;
    }
    final source = j['submissionSource'] as String?;
    if (source != null && source.isNotEmpty) {
      return source != 'HOST_DIRECT';
    }
    return null;
  }

  static ListingContactInfo? _parseContactInfo(Json j) {
    final map = j['contactInfo'] is Map ? asJson(j['contactInfo']) : j;
    final name = (map['name'] as String?)?.trim();
    final phone = (map['phoneNumber'] as String?)?.trim();
    final whatsapp = (map['whatsappNumber'] as String?)?.trim();
    if ((name == null || name.isEmpty) &&
        (phone == null || phone.isEmpty) &&
        (whatsapp == null || whatsapp.isEmpty)) {
      return null;
    }
    return ListingContactInfo(
      name: (name == null || name.isEmpty) ? null : name,
      phoneNumber: (phone == null || phone.isEmpty) ? null : phone,
      whatsappNumber: (whatsapp == null || whatsapp.isEmpty) ? null : whatsapp,
    );
  }

  static Map<String, dynamic>? _contactInfoToJson(ListingContactInfo? c) {
    if (c == null || c.isEmpty) return null;
    String? opt(String? s) {
      final t = s?.trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    final map = cleanBody({
      'name': opt(c.name),
      'phoneNumber': opt(c.phoneNumber),
      'whatsappNumber': opt(c.whatsappNumber),
    });
    return map.isEmpty ? null : map;
  }

  static Map<String, dynamic> createToJson(ListingCreateParams p) => cleanBody({
        'title': p.title,
        'description': p.description,
        'tagline': p.tagline,
        'rent': p.rent,
        'deposit': p.deposit,
        'address': p.address,
        'latitude': p.latitude,
        'longitude': p.longitude,
        'pricingType': enumToApi(p.pricingType),
        'propertyType': enumToApi(p.propertyType),
        'roomType': enumToApi(p.roomType),
        'maxGuests': p.maxGuests,
        'bedrooms': p.bedrooms,
        'beds': p.beds,
        'bathrooms': p.bathrooms,
        'areaSqFt': p.areaSqFt,
        'availableFrom':
            p.availableFrom == null ? null : toApiDateTime(p.availableFrom!),
        'minStayMonths': p.minStayMonths,
        'houseRules': p.houseRules,
        'amenityIds': p.amenityIds,
        'area':
            (p.area == null || p.area!.trim().isEmpty) ? null : p.area!.trim(),
        'bookingMode': p.bookingMode == null ? null : enumToApi(p.bookingMode!),
        'negotiable': p.negotiable,
        'isThirdPartyListing': p.isThirdPartyListing,
        'contactInfo': _contactInfoToJson(p.contactInfo),
      });

  static Map<String, dynamic> updateToJson(ListingUpdateParams p) => cleanBody({
        'title': p.title,
        'description': p.description,
        'tagline': p.tagline,
        'rent': p.rent,
        'deposit': p.deposit,
        'address': p.address,
        'latitude': p.latitude,
        'longitude': p.longitude,
        'pricingType': p.pricingType == null ? null : enumToApi(p.pricingType!),
        'available': p.available,
        'maxGuests': p.maxGuests,
        'bedrooms': p.bedrooms,
        'beds': p.beds,
        'bathrooms': p.bathrooms,
        'areaSqFt': p.areaSqFt,
        'propertyType':
            p.propertyType == null ? null : enumToApi(p.propertyType!),
        'roomType': p.roomType == null ? null : enumToApi(p.roomType!),
        'availableFrom':
            p.availableFrom == null ? null : toApiDateTime(p.availableFrom!),
        'minStayMonths': p.minStayMonths,
        'houseRules': p.houseRules,
        'amenityIds': p.amenityIds,
        'area': p.area,
        'bookingMode': p.bookingMode == null ? null : enumToApi(p.bookingMode!),
        'negotiable': p.negotiable,
        'isThirdPartyListing': p.isThirdPartyListing,
        'contactInfo': _contactInfoToJson(p.contactInfo),
      });

  /// ListingFilterRequest, flattened into query params.
  static Map<String, dynamic> filterToQuery(ListingFilter f) => cleanQuery({
        'keyword': f.keyword,
        'minPrice': f.minPrice,
        'maxPrice': f.maxPrice,
        'latitude': f.latitude,
        'longitude': f.longitude,
        'radiusKm': f.radiusKm,
        'propertyType':
            f.propertyType == null ? null : enumToApi(f.propertyType!),
        'address': f.address,
        'verifiedOnly': f.verifiedOnly,
        'amenityIds': f.amenityIds,
      });
}

/// One entry of a presign response: where to PUT the file and the key to sync afterwards.
class PresignedFile {
  const PresignedFile(
      {required this.objectKey,
      required this.uploadUrl,
      required this.publicUrl});
  final String objectKey;
  final String uploadUrl;
  final String publicUrl;

  factory PresignedFile.fromJson(Json j) => PresignedFile(
        objectKey: '${j['objectKey']}',
        uploadUrl: '${j['uploadUrl']}',
        publicUrl: '${j['publicUrl'] ?? ''}',
      );
}
