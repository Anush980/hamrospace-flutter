import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/rating_stars.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/core/utils/image_types.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hamrospace/features/review/presentation/providers/review_providers.dart';

/// `POST /v1/reviews` (only for completed bookings). Pops with `true` on success.
class ReviewSheet extends ConsumerStatefulWidget {
  const ReviewSheet({super.key, required this.bookingId, required this.listingId, required this.listingTitle});
  final String bookingId;
  final String listingId;
  final String listingTitle;

  static Future<bool?> show(BuildContext context,
          {required String bookingId, required String listingId, required String listingTitle}) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => ReviewSheet(bookingId: bookingId, listingId: listingId, listingTitle: listingTitle),
      );

  @override
  ConsumerState<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<ReviewSheet> {
  final _comment = TextEditingController();
  final List<String> _photos = [];
  int _rating = 0;
  bool _ratingError = false;
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
    if (picked.isEmpty || !mounted) return;
    setState(() {
      for (final x in picked) {
        if (_photos.length < 3 && imageContentType(x.path) != null) _photos.add(x.path);
      }
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_rating == 0) {
      setState(() => _ratingError = true);
      return;
    }
    setState(() {
      _loading = true;
      _failure = null;
    });
    // Photos first (presign -> upload), then the review with their keys.
    var keys = const <String>[];
    if (_photos.isNotEmpty) {
      final up = await ref.read(uploadReviewImagesProvider)(widget.bookingId, _photos);
      if (!mounted) return;
      switch (up) {
        case Success(:final data):
          keys = data;
        case Err(:final failure):
          setState(() {
            _loading = false;
            _failure = failure;
          });
          return;
      }
    }
    final result = await ref.read(createReviewProvider)(ReviewCreateParams(
      bookingId: widget.bookingId,
      listingId: widget.listingId,
      rating: _rating,
      comment: _comment.text,
      imageObjectKeys: keys,
    ));
    if (!mounted) return;
    switch (result) {
      case Success():
        ref.invalidate(listingReviewsProvider(widget.listingId));
        Navigator.of(context).pop(true);
      case Err(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('Rate your stay', style: t.headlineMedium),
          const SizedBox(height: 4),
          Text(widget.listingTitle, style: t.bodyMedium),
          const SizedBox(height: 20),
          if (_failure != null) ...[ErrorBanner(_failure!.displayMessage), const SizedBox(height: 16)],
          Center(
            child: RatingStars(
              rating: _rating.toDouble(),
              size: 40,
              onChanged: _loading ? null : (v) => setState(() {
                    _rating = v;
                    _ratingError = false;
                  }),
            ),
          ),
          if (_ratingError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                child: Text('Tap a star to rate',
                    style: t.bodySmall?.copyWith(color: p.error, fontSize: 12)),
              ),
            ),
          const SizedBox(height: 20),
          AppTextField(
            label: 'Comment (optional)',
            controller: _comment,
            hint: 'What was it like?',
            maxLines: 4,
            errorText: _failure?.errorFor('comment'),
            enabled: !_loading,
          ),
          const SizedBox(height: 16),
          Text('Photos (optional, up to 3)', style: t.labelMedium),
          const SizedBox(height: 8),
          Row(children: [
            for (var i = 0; i < _photos.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(_photos[i]), width: 72, height: 72, fit: BoxFit.cover),
                  ),
                  Positioned(
                    right: 2,
                    top: 2,
                    child: GestureDetector(
                      onTap: _loading ? null : () => setState(() => _photos.removeAt(i)),
                      child: const CircleAvatar(radius: 11, backgroundColor: Color(0xAA000000), child: Icon(Icons.close_rounded, size: 14, color: Colors.white)),
                    ),
                  ),
                ]),
              ),
            if (_photos.length < 3)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _loading ? null : _pickPhotos,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.inputBorder)),
                  child: Icon(Icons.add_photo_alternate_outlined, color: p.accent),
                ),
              ),
          ]),
          const SizedBox(height: 24),
          AppButton(label: 'Submit review', loading: _loading, onPressed: _submit),
        ]),
      ),
    );
  }
}
