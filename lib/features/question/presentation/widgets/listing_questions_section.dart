import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_owner.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';
import 'package:hamrospace/features/question/presentation/providers/question_providers.dart';
import 'package:hamrospace/features/question/presentation/widgets/question_text_sheet.dart';

const _pageStep = 5;

class ListingQuestionsSection extends ConsumerStatefulWidget {
  const ListingQuestionsSection({super.key, required this.listing, this.focusWhenReady = false});
  final ListingDetail listing;

  /// True when arriving from a Q&A notification: scroll the section into view.
  final bool focusWhenReady;

  @override
  ConsumerState<ListingQuestionsSection> createState() => _ListingQuestionsSectionState();
}

class _ListingQuestionsSectionState extends ConsumerState<ListingQuestionsSection> {
  int _size = _pageStep;

  @override
  void initState() {
    super.initState();
    if (widget.focusWhenReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          alignment: 0.05,
        );
      });
    }
  }

  String get _listingId => widget.listing.id;

  void _refresh() => ref.invalidate(listingQuestionsProvider);

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _ask() async {
    final posted = await QuestionTextSheet.show(
      context,
      title: 'Ask the host',
      label: 'Your question',
      submitLabel: 'Post question',
      helper: 'Keep it clear: $questionMinLength-$questionMaxLength characters.',
      onSubmit: (text) async {
        final result = await ref.read(questionRepositoryProvider).ask(_listingId, text);
        result.fold((f) => throw f, (_) {});
      },
    );
    if (posted == true) {
      _refresh();
      _toast('Question posted. The host will be notified.');
    }
  }

  Future<void> _edit(ListingQuestion q) async {
    final saved = await QuestionTextSheet.show(
      context,
      title: 'Edit your question',
      label: 'Question',
      submitLabel: 'Save',
      initialText: q.questionText,
      onSubmit: (text) async {
        final result = await ref.read(questionRepositoryProvider).update(q.id, text);
        result.fold((f) => throw f, (_) {});
      },
    );
    if (saved == true) {
      _refresh();
      _toast('Question updated.');
    }
  }

  Future<void> _reply(ListingQuestion q) async {
    final saved = await QuestionTextSheet.show(
      context,
      title: q.answered ? 'Edit your reply' : 'Reply to the question',
      label: 'Your reply',
      submitLabel: q.answered ? 'Save reply' : 'Post reply',
      initialText: q.replyText ?? '',
      helper: q.questionText,
      onSubmit: (text) async {
        final result = await ref.read(questionRepositoryProvider).reply(q.id, text);
        result.fold((f) => throw f, (_) {});
      },
    );
    if (saved == true) {
      _refresh();
      _toast(q.answered ? 'Reply updated.' : 'Reply posted.');
    }
  }

  Future<void> _delete(ListingQuestion q) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this question?'),
        content: const Text(
            'Your question and the host reply will be removed from this listing. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (sure != true) return;
    final result = await ref.read(questionRepositoryProvider).remove(q.id);
    result.fold((f) {
      _toast(f.displayMessage);
    }, (_) {
      _refresh();
      _toast('Question deleted.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ref_ = Theme.of(context).colorScheme;
    final async = ref.watch(listingQuestionsProvider((listingId: _listingId, size: _size)));

    final auth = ref.watch(authControllerProvider);
    final signedIn = auth.status == AuthStatus.authenticated;
    final isHost = isListingOwner(widget.listing, auth.user?.email);
    final myUserId = signedIn ? ref.watch(myProfileProvider).valueOrNull?.userId : null;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Questions & answers', style: t.titleLarge),
      const SizedBox(height: 12),
      async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Row(children: [
          Expanded(
            child: Text(
              e is Failure ? e.displayMessage : 'Could not load questions.',
              style: t.bodyMedium,
            ),
          ),
          TextButton(onPressed: _refresh, child: const Text('Retry')),
        ]),
        data: (page) {
          final items = page.items;
          // Same call to action in both the empty and the populated state.
          Widget cta() {
            if (!signedIn) {
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Log in to ask the host a question.',
                  style: t.bodySmall?.copyWith(color: ref_.onSurfaceVariant),
                ),
              );
            }
            if (isHost) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AppButton(
                label: 'Ask a question',
                icon: Icons.help_outline_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: _ask,
              ),
            );
          }

          if (items.isEmpty) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('No questions yet. Ask the host anything!', style: t.bodyMedium),
              cta(),
            ]);
          }

          final hasMore = page.totalElements > items.length;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final q in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _QuestionCard(
                  question: q,
                  isHost: isHost,
                  // Authors are matched by user id; the email fallback keeps the
                  // owner menu working when the profile has not loaded yet.
                  isAuthor: (myUserId != null && q.authorId == myUserId) ||
                      (!isHost && signedIn && q.authorName == auth.user?.displayName),
                  onEdit: () => _edit(q),
                  onDelete: () => _delete(q),
                  onReply: () => _reply(q),
                ),
              ),
            if (hasMore)
              AppButton(
                label: 'View all questions',
                variant: AppButtonVariant.secondary,
                onPressed: () => setState(() => _size += _pageStep),
              ),
            cta(),
          ]);
        },
      ),
    ]);
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.isHost,
    required this.isAuthor,
    required this.onEdit,
    required this.onDelete,
    required this.onReply,
  });

  final ListingQuestion question;
  final bool isHost;
  final bool isAuthor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final q = question;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              q.authorName?.trim().isNotEmpty == true ? q.authorName!.trim() : 'Guest',
              style: t.titleSmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isAuthor || isHost)
            PopupMenuButton<String>(
              tooltip: 'Question actions',
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
                if (value == 'reply') onReply();
              },
              itemBuilder: (_) => [
                if (isAuthor && !q.answered)
                  const PopupMenuItem(value: 'edit', child: Text('Edit question')),
                if (isAuthor) const PopupMenuItem(value: 'delete', child: Text('Delete question')),
                if (isHost)
                  PopupMenuItem(
                    value: 'reply',
                    child: Text(q.answered ? 'Edit reply' : 'Reply'),
                  ),
              ],
            ),
        ]),
        const SizedBox(height: 6),
        Text(q.questionText, style: t.bodyLarge),
        if (q.answered && q.replyText != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const AppTag('Host'),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    q.repliedByName?.trim().isNotEmpty == true ? q.repliedByName!.trim() : 'Host',
                    style: t.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(q.replyText!, style: t.bodyMedium),
            ]),
          ),
        ],
        if (isHost) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onReply,
              icon: const Icon(Icons.reply_rounded, size: 18),
              label: Text(q.answered ? 'Edit reply' : 'Reply'),
            ),
          ),
        ],
      ]),
    );
  }
}
