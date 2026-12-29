import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/notification/data/models/notification_model.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/question/data/models/listing_question_model.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';
import 'package:hamrospace/features/question/presentation/providers/question_providers.dart';
import 'package:hamrospace/features/question/presentation/widgets/listing_questions_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HostAuth extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(AuthUser(
        email: 'host@hamrospace.dev',
        fullName: 'Host Person',
        emailVerified: true,
        role: UserRole.user,
      ));
}

class _GuestAuth extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();
}

ListingDetail _listing({String? hostEmail}) => ListingDetail(
      id: 'l-1',
      title: '1BHK Flat',
      description: 'Clean flat',
      rent: 12000,
      address: 'Biratnagar',
      latitude: 0,
      longitude: 0,
      status: ListingStatus.active,
      pricingType: PricingType.perMonth,
      propertyType: PropertyType.flat,
      roomType: RoomType.entirePlace,
      host: hostEmail == null
          ? null
          : ListingHost(userId: 'host-1', email: hostEmail, fullName: 'Host Person'),
    );

ListingQuestion _question({bool answered = false}) => ListingQuestion(
      id: 'q-1',
      listingId: 'l-1',
      questionText: 'Is the flat available from next month?',
      authorId: 'user-1',
      authorName: 'Asker Person',
      answered: answered,
      status: answered ? QuestionStatus.answered : QuestionStatus.open,
      replyText: answered ? 'Yes, it is available from the 1st.' : null,
      repliedByName: answered ? 'Host Person' : null,
      repliedAt: answered ? DateTime(2026, 12, 29) : null,
      createdAt: DateTime(2026, 12, 28),
    );

PageResult<ListingQuestion> _page(List<ListingQuestion> items) => PageResult(
      items: items,
      page: 0,
      size: 5,
      totalElements: items.length,
      totalPages: 1,
      hasNext: false,
      hasPrevious: false,
    );

void main() {
  group('question text validation', () {
    test('enforces the 10-1000 character window', () {
      expect(questionTextError(''), 'Please write your question first.');
      expect(questionTextError('too short'), contains('at least'));
      expect(questionTextError('  a sensible question  '), isNull);
      expect(questionTextError('x' * (questionMaxLength + 1)), contains('under'));
    });
  });

  group('question parsing', () {
    test('reads an answered question with its host reply', () {
      final q = ListingQuestionModel.fromJson({
        'id': 'q-1',
        'listingId': 'l-1',
        'questionText': 'Is parking included?',
        'authorId': 'u-1',
        'authorName': 'Asker',
        'replyText': 'Yes, one spot.',
        'repliedBy': 'h-1',
        'repliedByName': 'Host',
        'answered': true,
        'status': 'ANSWERED',
        'createdAt': '2026-12-28T10:00:00Z',
      });
      expect(q.answered, isTrue);
      expect(q.status, QuestionStatus.answered);
      expect(q.replyText, 'Yes, one spot.');
      expect(q.repliedByName, 'Host');
    });

    test('reads an open question', () {
      final q = ListingQuestionModel.fromJson({
        'id': 'q-2',
        'listingId': 'l-1',
        'questionText': 'Can I visit?',
        'answered': false,
        'status': 'OPEN',
      });
      expect(q.answered, isFalse);
      expect(q.status, QuestionStatus.open);
      expect(q.replyText, isNull);
    });
  });

  group('notification types', () {
    test('maps the Q&A notification types', () {
      expect(NotificationModel.fromJson({'id': 'n1', 'type': 'LISTING_QUESTION_ASKED'}).type,
          NotificationType.questionAsked);
      expect(NotificationModel.fromJson({'id': 'n2', 'type': 'LISTING_QUESTION_REPLIED'}).type,
          NotificationType.questionReplied);
    });
  });

  Future<void> pumpSection(
    WidgetTester tester, {
    required ListingDetail listing,
    required PageResult<ListingQuestion> page,
    required AuthController auth,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => auth),
          myProfileProvider.overrideWith((ref) async => const UserProfile(
                userId: 'host-1',
                email: 'host@hamrospace.dev',
                role: UserRole.user,
              )),
          listingQuestionsProvider((listingId: listing.id, size: 5)).overrideWith((ref) async => page),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ListingQuestionsSection(listing: listing),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the empty state for a listing with no questions', (tester) async {
    await pumpSection(
      tester,
      listing: _listing(),
      page: _page(const []),
      auth: _GuestAuth(),
    );
    expect(find.text('No questions yet. Ask the host anything!'), findsOneWidget);
    expect(find.text('Log in to ask the host a question.'), findsOneWidget);
  });

  testWidgets('shows the host badge on the reply for guests', (tester) async {
    await pumpSection(
      tester,
      listing: _listing(),
      page: _page([_question(answered: true)]),
      auth: _GuestAuth(),
    );
    expect(find.text('Is the flat available from next month?'), findsOneWidget);
    expect(find.text('Yes, it is available from the 1st.'), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
  });

  testWidgets('offers the reply action to the listing host', (tester) async {
    await pumpSection(
      tester,
      listing: _listing(hostEmail: 'host@hamrospace.dev'),
      page: _page([_question()]),
      auth: _HostAuth(),
    );
    expect(find.text('Reply'), findsOneWidget);
    expect(find.text('Ask a question'), findsNothing);
  });

  testWidgets('offers the ask action to a signed-in guest', (tester) async {
    await pumpSection(
      tester,
      listing: _listing(hostEmail: 'other@hamrospace.dev'),
      page: _page([_question()]),
      auth: _HostAuth(),
    );
    expect(find.text('Ask a question'), findsOneWidget);
    expect(find.text('Reply'), findsNothing);
  });
}
