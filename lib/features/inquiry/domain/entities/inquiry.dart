enum InquiryStatus { pending, accepted, rejected, cancelled }

extension InquiryStatusLabel on InquiryStatus {
  String get label => switch (this) {
        InquiryStatus.pending => 'Pending',
        InquiryStatus.accepted => 'Accepted',
        InquiryStatus.rejected => 'Rejected',
        InquiryStatus.cancelled => 'Cancelled',
      };
}

InquiryStatus inquiryStatusFromApi(Object? raw) {
  if (raw is String) {
    for (final status in InquiryStatus.values) {
      if (status.name.toUpperCase() == raw) return status;
    }
  }
  return InquiryStatus.pending;
}

class Inquiry {
  const Inquiry({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.inquirerId,
    required this.inquirerName,
    required this.status,
    this.message,
    this.visitRequestedAt,
    this.hostNote,
    this.createdAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String inquirerId;
  final String inquirerName;
  final InquiryStatus status;
  final String? message;
  final DateTime? visitRequestedAt;
  final String? hostNote;
  final DateTime? createdAt;

  bool get canCancel => status == InquiryStatus.pending;
  bool get canDecide => status == InquiryStatus.pending;
}

class InquiryCreateParams {
  const InquiryCreateParams({
    required this.listingId,
    this.message,
    this.visitRequestedAt,
  });

  final String listingId;
  final String? message;
  final DateTime? visitRequestedAt;
}
