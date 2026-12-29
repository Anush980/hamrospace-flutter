import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';
import 'package:hamrospace/features/question/presentation/providers/question_providers.dart';

/// Shared bottom sheet for asking, editing or replying with a 10-1000 character field.
class QuestionTextSheet extends ConsumerStatefulWidget {
  const QuestionTextSheet({
    super.key,
    required this.title,
    required this.label,
    required this.onSubmit,
    this.helper,
    this.initialText = '',
    this.submitLabel = 'Post',
  });

  final String title;
  final String label;
  final String? helper;
  final String initialText;
  final String submitLabel;
  final Future<void> Function(String text) onSubmit;

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String label,
    required Future<void> Function(String text) onSubmit,
    String? helper,
    String initialText = '',
    String submitLabel = 'Post',
  }) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => QuestionTextSheet(
          title: title,
          label: label,
          onSubmit: onSubmit,
          helper: helper,
          initialText: initialText,
          submitLabel: submitLabel,
        ),
      );

  @override
  ConsumerState<QuestionTextSheet> createState() => _QuestionTextSheetState();
}

class _QuestionTextSheetState extends ConsumerState<QuestionTextSheet> {
  late final _text = TextEditingController(text: widget.initialText);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final problem = questionTextError(_text.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_text.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is Failure ? e.displayMessage : 'Could not send that. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final length = _text.text.trim().length;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (widget.helper != null) ...[
            Text(widget.helper!, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: _text,
            autofocus: true,
            maxLines: 4,
            maxLength: questionMaxLength,
            enabled: !_busy,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              labelText: widget.label,
              errorText: _error,
              counterText: '$length/$questionMaxLength',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: widget.submitLabel,
              loading: _busy,
              onPressed: _busy ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}
