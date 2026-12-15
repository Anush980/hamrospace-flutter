import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/utils/maps_launcher.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:url_launcher/url_launcher.dart';

Uri whatsappUri(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return Uri.parse('https://wa.me/$digits');
}

Future<void> launchContactUri(
  BuildContext context,
  Uri uri,
  String errorMessage,
) async {
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }
}

Future<void> callBookingHost(
  BuildContext context,
  WidgetRef ref, {
  required String bookingId,
  String? ownerPhone,
}) async {
  var phone = (ownerPhone ?? '').trim();
  if (phone.isEmpty) {
    try {
      final detail = await ref.read(bookingDetailProvider(bookingId).future);
      phone = (detail.ownerPhone ?? '').trim();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load host contact.')),
        );
      }
      return;
    }
  }
  if (!context.mounted) return;
  if (phone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Host contact is not available.')),
    );
    return;
  }
  await launchContactUri(
    context,
    Uri(scheme: 'tel', path: phone),
    'Could not open phone dialer.',
  );
}

bool _hasCoords(double? lat, double? lng) =>
    lat != null && lng != null && !(lat == 0 && lng == 0);

Future<void> navigateToBookingLocation(
  BuildContext context,
  WidgetRef ref, {
  required String bookingId,
  required String listingId,
  double? latitude,
  double? longitude,
}) async {
  try {
    var lat = latitude;
    var lng = longitude;
    if (!_hasCoords(lat, lng)) {
      final detail = await ref.read(bookingDetailProvider(bookingId).future);
      lat = detail.listingLatitude;
      lng = detail.listingLongitude;
    }
    if (!_hasCoords(lat, lng)) {
      final listing = await ref.read(listingDetailProvider(listingId).future);
      if (listing.hasLocation) {
        lat = listing.latitude;
        lng = listing.longitude;
      } else {
        lat = null;
        lng = null;
      }
    }
    if (!context.mounted) return;
    if (_hasCoords(lat, lng)) {
      final opened = await launchGoogleMapsDirections(lat!, lng!);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location not available for this listing.'),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load location.')),
      );
    }
  }
}

Future<void> viewBookingLocation(
  BuildContext context,
  WidgetRef ref, {
  required String bookingId,
  required String listingId,
  double? latitude,
  double? longitude,
}) async {
  try {
    var lat = latitude;
    var lng = longitude;
    var listingAddress = '';

    if (!_hasCoords(lat, lng)) {
      final detail = await ref.read(bookingDetailProvider(bookingId).future);
      lat = detail.listingLatitude;
      lng = detail.listingLongitude;
    }
    if (!_hasCoords(lat, lng)) {
      final listing = await ref.read(listingDetailProvider(listingId).future);
      listingAddress = listing.address.trim();
      if (listing.hasLocation) {
        lat = listing.latitude;
        lng = listing.longitude;
      }
    }
    if (!context.mounted) return;

    if (_hasCoords(lat, lng)) {
      await openBookingLocationInMaps(context, lat!, lng!);
      return;
    }

    // Same fallback as the map card's "Open map" button.
    if (listingAddress.isNotEmpty) {
      final opened = await launchGoogleMapsQuery(listingAddress);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps.')),
        );
      }
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location not available for this listing.'),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load location.')),
      );
    }
  }
}

Future<void> openBookingLocationInMaps(
  BuildContext context,
  double lat,
  double lng,
) async {
  final opened = await launchGoogleMapsLocation(lat, lng);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open Google Maps.')),
    );
  }
}
