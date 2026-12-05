import 'package:hamrospace/features/listing/domain/entities/listing.dart';

/// Modes exposed by the app. Backend also supports `all`, but the UI intentionally
/// uses best match / nearest only.
enum RecommendationMode {
  bestMatch('best_match'),
  nearest('nearest');

  const RecommendationMode(this.apiValue);
  final String apiValue;
}

/// A ranked listing returned by the recommendation API.
class RecommendedListing {
  const RecommendedListing({
    required this.listing,
    this.score,
    this.distanceKm,
  });

  final ListingSummary listing;
  final double? score;
  final double? distanceKm;
}
