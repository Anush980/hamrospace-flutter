import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/inquiry/domain/entities/inquiry.dart';

class InquiryModel {
  const InquiryModel._();

  static Inquiry fromJson(Json j) => Inquiry(
        id: '${j['id'] ?? ''}',
        listingId: '${j['listingId'] ?? ''}',
        listingTitle: '${j['listingTitle'] ?? ''}',
        inquirerId: '${j['inquirerId'] ?? ''}',
        inquirerName: '${j['inquirerName'] ?? ''}',
        status: enumFromApi(InquiryStatus.values, j['status'],
            fallback: InquiryStatus.pending),
        message: j['message'] as String?,
        visitRequestedAt: asDate(j['visitRequestedAt']),
        hostNote: j['hostNote'] as String?,
        createdAt: asDate(j['createdAt']),
      );

  static Map<String, dynamic> createToJson(InquiryCreateParams p) => cleanBody({
        'listingId': p.listingId,
        'message': p.message?.trim().isEmpty == true ? null : p.message?.trim(),
        'visitRequestedAt': p.visitRequestedAt == null
            ? null
            : toApiDateTime(p.visitRequestedAt!),
      });

  static Map<String, dynamic> decisionToJson(String? hostNote) => cleanBody({
        'hostNote': hostNote?.trim().isEmpty == true ? null : hostNote?.trim(),
      });
}
