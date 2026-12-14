import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';

class RecommendationModel {
  const RecommendationModel._();

  /// Backend item: { listing: ListingSummaryResponse, score, distanceKm, breakdown }.
  ///
  /// We parse to ListingSummary and carry distanceKm so existing cards/paging do not
  /// need a second entity type. score/breakdown are intentionally not exposed in UI.
  static ListingSummary fromJson(Object? raw) {
    final j = asJson(raw);
    final listing = ListingModel.summaryFromJson(j['listing']);
    return ListingSummary(
      id: listing.id,
      title: listing.title,
      slug: listing.slug,
      tagline: listing.tagline,
      rent: listing.rent,
      pricingType: listing.pricingType,
      address: listing.address,
      propertyType: listing.propertyType,
      roomType: listing.roomType,
      verified: listing.verified,
      available: listing.available,
      active: listing.active,
      averageRating: listing.averageRating,
      reviewCount: listing.reviewCount,
      coverImageUrl: listing.coverImageUrl,
      rejectionReason: listing.rejectionReason,
      area: listing.area,
      latitude: listing.latitude,
      longitude: listing.longitude,
      bookingMode: listing.bookingMode,
      negotiable: listing.negotiable,
      distanceKm: asDouble(j['distanceKm']),
    );
  }
}
