import 'package:flutter/material.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/widgets/app_button.dart';

class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.topics,
    required this.onSubmit,
    this.successMessage =
        'Report submitted. Thank you for helping us improve HamroSpace.',
  });

  final String title;
  final String? subtitle;
  final List<(String code, String label)> topics;
  final Future<Result<void>> Function(String topic, String? message) onSubmit;
  final String successMessage;

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<(String code, String label)> topics,
    required Future<Result<void>> Function(String topic, String? message)
        onSubmit,
    String successMessage =
        'Report submitted. Thank you for helping us improve HamroSpace.',
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportSheet(
        title: title,
        subtitle: subtitle,
        topics: topics,
        onSubmit: onSubmit,
        successMessage: successMessage,
      ),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  late String _topic = widget.topics.first.$1;
  final _message = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final msg = _message.text.trim();
    if (_topic == 'OTHER' && msg.isEmpty) {
      setState(() => _error = 'Please describe the issue.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await widget.onSubmit(_topic, msg.isEmpty ? null : msg);
    if (!mounted) return;
    setState(() => _submitting = false);
    switch (res) {
      case Success():
        Navigator.pop(context);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(widget.successMessage)));
      case Err(:final failure):
        setState(() => _error = failure.displayMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 16 + bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: t.titleLarge),
              if ((widget.subtitle ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  widget.subtitle!,
                  style: t.bodySmall?.copyWith(color: p.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in widget.topics)
                    ChoiceChip(
                      label: Text(r.$2),
                      selected: _topic == r.$1,
                      selectedColor: p.ink,
                      labelStyle: t.bodySmall?.copyWith(
                        color: _topic == r.$1 ? p.canvas : p.body,
                        fontWeight: FontWeight.w600,
                      ),
                      backgroundColor: p.surfaceAlt,
                      side: BorderSide(
                        color: _topic == r.$1 ? p.ink : p.line,
                      ),
                      showCheckmark: false,
                      onSelected: (_) => setState(() {
                        _topic = r.$1;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _message,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: _topic == 'OTHER'
                      ? 'Details (required)'
                      : 'Extra details (optional)',
                  hintText: 'Add more details if needed...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(_error!, style: t.bodySmall?.copyWith(color: p.error)),
              ],
              const SizedBox(height: 12),
              AppButton(
                label: 'Submit report',
                loading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
