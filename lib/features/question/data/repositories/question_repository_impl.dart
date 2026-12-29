import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/question/data/datasources/question_remote_data_source.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';
import 'package:hamrospace/features/question/domain/repositories/question_repository.dart';

class QuestionRepositoryImpl implements QuestionRepository {
  const QuestionRepositoryImpl(this._remote);
  final QuestionRemoteDataSource _remote;

  @override
  Future<Result<PageResult<ListingQuestion>>> forListing(String listingId, PageRequest page) =>
      guard(() => _remote.forListing(listingId, page));

  @override
  Future<Result<ListingQuestion>> ask(String listingId, String questionText) =>
      guard(() => _remote.ask(listingId, questionText));

  @override
  Future<Result<ListingQuestion>> update(String questionId, String questionText) =>
      guard(() => _remote.update(questionId, questionText));

  @override
  Future<Result<ListingQuestion>> remove(String questionId) => guard(() => _remote.remove(questionId));

  @override
  Future<Result<ListingQuestion>> reply(String questionId, String replyText) =>
      guard(() => _remote.reply(questionId, replyText));
}
