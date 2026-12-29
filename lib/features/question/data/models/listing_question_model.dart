import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';

class ListingQuestionModel {
  const ListingQuestionModel._();

  static ListingQuestion fromJson(Object? raw) {
    final j = asJson(raw);
    return ListingQuestion(
      id: '${j['id']}',
      listingId: '${j['listingId']}',
      questionText: '${j['questionText'] ?? ''}',
      authorId: j['authorId'] == null ? null : '${j['authorId']}',
      authorName: j['authorName'] as String?,
      replyText: j['replyText'] as String?,
      repliedBy: j['repliedBy'] == null ? null : '${j['repliedBy']}',
      repliedByName: j['repliedByName'] as String?,
      repliedAt: asDate(j['repliedAt']),
      answered: j['answered'] == true,
      status: _status(j['status'] as String?),
      createdAt: asDate(j['createdAt']),
    );
  }

  static QuestionStatus _status(String? raw) => switch (raw) {
        'OPEN' => QuestionStatus.open,
        'ANSWERED' => QuestionStatus.answered,
        'DELETED' => QuestionStatus.deleted,
        _ => QuestionStatus.unknown,
      };
}
