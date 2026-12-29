import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/question/data/datasources/question_remote_data_source.dart';
import 'package:hamrospace/features/question/data/repositories/question_repository_impl.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';
import 'package:hamrospace/features/question/domain/repositories/question_repository.dart';

final questionRepositoryProvider = Provider<QuestionRepository>((ref) => QuestionRepositoryImpl(
      QuestionRemoteDataSource(ref.watch<ApiClient>(apiClientProvider)),
    ));

typedef QuestionFeedKey = ({String listingId, int size});

/// One page window of a listing's Q&A. A bigger `size` is the "load more" state.
final listingQuestionsProvider =
    FutureProvider.autoDispose.family<PageResult<ListingQuestion>, QuestionFeedKey>((ref, key) async {
  final result = await ref.watch(questionRepositoryProvider).forListing(
        key.listingId,
        PageRequest(size: key.size),
      );
  return result.fold((f) => throw f, (p) => p);
});

/// Client-side guard matching the backend's 10-1000 character rule.
String? questionTextError(String text) {
  final length = text.trim().length;
  if (length == 0) return 'Please write your question first.';
  if (length < questionMinLength) {
    return 'Needs at least $questionMinLength characters.';
  }
  if (length > questionMaxLength) {
    return 'Keep it under $questionMaxLength characters.';
  }
  return null;
}
