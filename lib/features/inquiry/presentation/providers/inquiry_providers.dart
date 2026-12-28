import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/inquiry/data/datasources/inquiry_remote_data_source.dart';
import 'package:hamrospace/features/inquiry/data/repositories/inquiry_repository.dart';
import 'package:hamrospace/features/inquiry/domain/entities/inquiry.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';

final inquiryRepositoryProvider = Provider<InquiryRepository>((ref) =>
    InquiryRepository(InquiryRemoteDataSource(ref.watch(apiClientProvider))));

final createInquiryProvider =
    Provider((ref) => CreateInquiry(ref.watch(inquiryRepositoryProvider)));
final cancelInquiryProvider =
    Provider((ref) => CancelInquiry(ref.watch(inquiryRepositoryProvider)));
final decideInquiryProvider =
    Provider((ref) => DecideInquiry(ref.watch(inquiryRepositoryProvider)));

class CreateInquiry {
  const CreateInquiry(this._repo);
  final InquiryRepository _repo;
  Future<Result<Inquiry>> call(InquiryCreateParams params) => _repo.create(params);
}

class CancelInquiry {
  const CancelInquiry(this._repo);
  final InquiryRepository _repo;
  Future<Result<Inquiry>> call(String id) => _repo.cancel(id);
}

class DecideInquiry {
  const DecideInquiry(this._repo);
  final InquiryRepository _repo;
  Future<Result<Inquiry>> accept(String id, {String? hostNote}) =>
      _repo.accept(id, hostNote: hostNote);
  Future<Result<Inquiry>> reject(String id, {String? hostNote}) =>
      _repo.reject(id, hostNote: hostNote);
}

final myInquiriesProvider = FutureProvider<List<Inquiry>>((ref) async {
  ref.watch(currentUserKeyProvider);
  final res = await ref.watch(inquiryRepositoryProvider).myInquiries();
  return res.fold((f) => throw f, (d) => d);
});

final hostInquiryRequestsProvider = FutureProvider<List<Inquiry>>((ref) async {
  ref.watch(currentUserKeyProvider);
  final res = await ref.watch(inquiryRepositoryProvider).hostRequests();
  return res.fold((f) => throw f, (d) => d);
});

/// Shared refresh helper so listing detail coordinates update after a decision.
void refreshInquiries(WidgetRef ref) {
  ref.invalidate(myInquiriesProvider);
  ref.invalidate(hostInquiryRequestsProvider);
  ref.invalidate(listingDetailProvider);
}
