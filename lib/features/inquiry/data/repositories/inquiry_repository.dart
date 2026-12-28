import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/inquiry/data/datasources/inquiry_remote_data_source.dart';
import 'package:hamrospace/features/inquiry/domain/entities/inquiry.dart';

class InquiryRepository {
  const InquiryRepository(this._remote);
  final InquiryRemoteDataSource _remote;

  Future<Result<Inquiry>> create(InquiryCreateParams params) =>
      guard(() => _remote.create(params));
  Future<Result<List<Inquiry>>> myInquiries() => guard(_remote.myInquiries);
  Future<Result<List<Inquiry>>> hostRequests() => guard(_remote.hostRequests);
  Future<Result<Inquiry>> accept(String id, {String? hostNote}) =>
      guard(() => _remote.accept(id, hostNote: hostNote));
  Future<Result<Inquiry>> reject(String id, {String? hostNote}) =>
      guard(() => _remote.reject(id, hostNote: hostNote));
  Future<Result<Inquiry>> cancel(String id) => guard(() => _remote.cancel(id));
}
