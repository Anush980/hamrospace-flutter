import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';

abstract interface class QuestionRepository {
  Future<Result<PageResult<ListingQuestion>>> forListing(String listingId, PageRequest page);
  Future<Result<ListingQuestion>> ask(String listingId, String questionText);
  Future<Result<ListingQuestion>> update(String questionId, String questionText);
  Future<Result<ListingQuestion>> remove(String questionId);
  Future<Result<ListingQuestion>> reply(String questionId, String replyText);
}
