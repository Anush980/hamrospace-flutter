import 'package:hamrospace/features/listing/domain/entities/listing.dart';

/// True when the signed-in user is the host of [listing].
///
/// Ownership is compared by email because the mobile auth session carries the
/// user's email (the listing detail exposes the host's email).
bool isListingOwner(ListingDetail listing, String? userEmail) {
  final hostEmail = listing.host?.email.trim().toLowerCase();
  final email = userEmail?.trim().toLowerCase();
  if (email == null || email.isEmpty || hostEmail == null || hostEmail.isEmpty) {
    return false;
  }
  return hostEmail == email;
}
