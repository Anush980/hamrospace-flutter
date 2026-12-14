import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:hamrospace/features/admin/data/models/admin_models.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';

final adminRemoteProvider = Provider<AdminRemoteDataSource>((ref) => AdminRemoteDataSource(ref.watch(apiClientProvider)));

final adminUsersProvider = FutureProvider.autoDispose<List<AdminUser>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getUsers());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminListingsProvider = FutureProvider.autoDispose<List<AdminListing>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getListings());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminReviewsProvider = FutureProvider.autoDispose<List<AdminReview>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getReviews());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminRefundRequestsProvider = FutureProvider.autoDispose<List<AdminRefundRequest>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getRefundRequests());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminAmenitiesProvider = FutureProvider.autoDispose<List<Amenity>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getAmenities());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminBroadcastsProvider = FutureProvider.autoDispose<List<AdminBroadcast>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getBroadcasts());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminReportedListingsProvider = FutureProvider.autoDispose<List<AdminReportedListingSummary>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getReportedListingSummaries());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminListingReportsProvider = FutureProvider.autoDispose.family<List<AdminListingReport>, String?>((ref, listingId) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getListingReports(listingId: listingId));
  return r.fold((f) => throw f, (p) => p.items);
});

final adminAppReportSummariesProvider = FutureProvider.autoDispose<List<AdminAppReportTopicSummary>>((ref) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getAppReportTopicSummaries());
  return r.fold((f) => throw f, (p) => p.items);
});

final adminAppReportsProvider = FutureProvider.autoDispose.family<List<AdminAppReport>, String?>((ref, topic) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getAppReports(topic: topic));
  return r.fold((f) => throw f, (p) => p.items);
});

final adminSettlementsProvider = FutureProvider.autoDispose.family<List<AdminSettlement>, bool>((ref, pendingOnly) async {
  final r = await guard(() => ref.watch(adminRemoteProvider).getSettlements(pendingOnly: pendingOnly));
  return r.fold((f) => throw f, (p) => p.items);
});
