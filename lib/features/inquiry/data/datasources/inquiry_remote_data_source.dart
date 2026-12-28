import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/inquiry/data/models/inquiry_model.dart';
import 'package:hamrospace/features/inquiry/domain/entities/inquiry.dart';

class InquiryRemoteDataSource {
  const InquiryRemoteDataSource(this._api);
  final ApiClient _api;

  Future<Inquiry> create(InquiryCreateParams params) => _api.post(
        ApiEndpoints.inquiries,
        body: InquiryModel.createToJson(params),
        parse: (d) => InquiryModel.fromJson(asJson(d)),
      );

  Future<List<Inquiry>> myInquiries() => _api.get(
        ApiEndpoints.myInquiries,
        parse: (d) => asList(d, (j) => InquiryModel.fromJson(j)),
      );

  Future<List<Inquiry>> hostRequests() => _api.get(
        ApiEndpoints.inquiryRequests,
        parse: (d) => asList(d, (j) => InquiryModel.fromJson(j)),
      );

  Future<Inquiry> accept(String id, {String? hostNote}) => _api.patch(
        ApiEndpoints.inquiryAccept(id),
        body: InquiryModel.decisionToJson(hostNote),
        parse: (d) => InquiryModel.fromJson(asJson(d)),
      );

  Future<Inquiry> reject(String id, {String? hostNote}) => _api.patch(
        ApiEndpoints.inquiryReject(id),
        body: InquiryModel.decisionToJson(hostNote),
        parse: (d) => InquiryModel.fromJson(asJson(d)),
      );

  Future<Inquiry> cancel(String id) => _api.patch(
        ApiEndpoints.inquiryCancel(id),
        parse: (d) => InquiryModel.fromJson(asJson(d)),
      );
}
