enum QuestionStatus { open, answered, deleted, unknown }

class ListingQuestion {
  const ListingQuestion({
    required this.id,
    required this.listingId,
    required this.questionText,
    this.authorId,
    this.authorName,
    this.replyText,
    this.repliedBy,
    this.repliedByName,
    this.repliedAt,
    this.answered = false,
    this.status = QuestionStatus.unknown,
    this.createdAt,
  });

  final String id;
  final String listingId;
  final String questionText;
  final String? authorId;
  final String? authorName;
  final String? replyText;
  final String? repliedBy;
  final String? repliedByName;
  final DateTime? repliedAt;
  final bool answered;
  final QuestionStatus status;
  final DateTime? createdAt;

  bool get isDeleted => status == QuestionStatus.deleted;
}

/// Character limits enforced by the backend (Jakarta Validation on the API).
const questionMinLength = 10;
const questionMaxLength = 1000;
