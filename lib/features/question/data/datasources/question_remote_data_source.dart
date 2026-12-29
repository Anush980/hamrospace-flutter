import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/question/data/models/listing_question_model.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';

class QuestionRemoteDataSource {
  const QuestionRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PageResult<ListingQuestion>> forListing(String listingId, PageRequest page) => _api.get(
        ApiEndpoints.listingQuestions(listingId),
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(d, ListingQuestionModel.fromJson),
      );

  Future<ListingQuestion> ask(String listingId, String questionText) => _api.post(
        ApiEndpoints.listingQuestions(listingId),
        body: {'questionText': questionText.trim()},
        parse: ListingQuestionModel.fromJson,
      );

  Future<ListingQuestion> update(String questionId, String questionText) => _api.put(
        ApiEndpoints.question(questionId),
        body: {'questionText': questionText.trim()},
        parse: ListingQuestionModel.fromJson,
      );

  Future<ListingQuestion> remove(String questionId) => _api.delete(
        ApiEndpoints.question(questionId),
        parse: ListingQuestionModel.fromJson,
      );

  Future<ListingQuestion> reply(String questionId, String replyText) => _api.post(
        ApiEndpoints.questionReply(questionId),
        body: {'replyText': replyText.trim()},
        parse: ListingQuestionModel.fromJson,
      );
}
