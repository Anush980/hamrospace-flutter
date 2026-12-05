import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/image_types.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/core/widgets/pin_map_picker.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/home/presentation/widgets/rent_services.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_templates.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

/// Add a listing in small steps. Text is pre-filled from the chosen type (and can be changed),
/// numbers are steppers, and the location is chosen on a map with search.
class AddListingScreen extends ConsumerStatefulWidget {
  const AddListingScreen({super.key, this.initial});

  /// When set, the wizard edits this listing instead of creating a new one.
  final ListingDetail? initial;

  @override
  ConsumerState<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends ConsumerState<AddListingScreen> {
  static const _stepCount = 8;
  static const _maxPhotos = 10;

  bool get _editing => widget.initial != null;

  final _basicsKey = GlobalKey<FormState>();
  final _textKey = GlobalKey<FormState>();
  final _priceKey = GlobalKey<FormState>();
  final _scroll = ScrollController();

  int _step = 0;

  /// True while a section was opened from the review screen, so Done/Skip
  /// should return there instead of moving to the next wizard step.
  bool _fromReview = false;

  // 0 type
  PropertyType _type = PropertyType.room;
  RoomType _space = RoomType.entirePlace;

  // 1 location + 2 address / basics
  double? _lat;
  double? _lng;
  final _address = TextEditingController();
  final _area = TextEditingController();
  bool _areaEdited = false;
  int _bedrooms = 1;
  int _beds = 1;
  int _bathrooms = 1;
  int _guests = 1;

  // 3 text
  final _title = TextEditingController();
  final _tagline = TextEditingController();
  final _description = TextEditingController();
  bool _titleEdited = false;
  bool _descriptionEdited = false;

  // 4 price
  final _rent = TextEditingController();
  PricingType _pricing = PricingType.perMonth;
  int _depositMonths = 1;
  int _minStay = 3;

  // 5 photos
  final List<_PhotoDraft> _photos = [];

  // 6 amenities and rules
  final Set<String> _amenities = {};
  final Set<String> _rules = {};
  final _customRule = TextEditingController();

  // submit
  bool _busy = false;
  String _busyLabel = '';
  Failure? _failure;
  String? _createdId;
  bool _photosFailed = false;

  ListingTemplate get _template => ListingTemplates.of(_type, _space,
      area: ListingTemplates.areaOf(
          _area.text.trim().isNotEmpty ? _area.text : _address.text));

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null) {
      _applyDefaults();
    } else {
      _prefill(initial);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final c in [
      _address,
      _area,
      _title,
      _tagline,
      _description,
      _rent,
      _customRule
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Change step and start it at the top.
  void _setStep(int step) {
    setState(() => _step = step);
    _scrollTop();
  }

  /// Sensible numbers for the chosen type.
  void _applyDefaults() {
    final t = ListingTemplates.of(_type, _space);
    _bedrooms = t.bedrooms;
    _beds = t.beds;
    _bathrooms = t.bathrooms;
    _guests = t.guests;
    _minStay = t.minStayMonths;
  }

  /// Load an existing listing into the wizard (edit mode).
  void _prefill(ListingDetail l) {
    _type = l.propertyType;
    _space = l.roomType;
    if (l.hasLocation) {
      _lat = l.latitude;
      _lng = l.longitude;
    }
    _address.text = l.address;
    _area.text = l.area ?? '';
    _areaEdited = true;
    _bedrooms = l.bedrooms ?? 0;
    _beds = l.beds ?? 0;
    _bathrooms = (l.bathrooms ?? 0).round();
    _guests = l.maxGuests ?? 1;
    _title.text = l.title;
    _tagline.text = l.tagline ?? '';
    _description.text = l.description;
    _titleEdited = true;
    _descriptionEdited = true;
    _rent.text = l.rent == l.rent.roundToDouble()
        ? l.rent.round().toString()
        : l.rent.toString();
    _pricing = l.pricingType;
    final deposit = l.deposit ?? 0;
    _depositMonths =
        l.rent <= 0 ? 0 : (deposit / l.rent).round().clamp(0, 3).toInt();
    _minStay = l.minStayMonths ?? 1;
    _photos
      ..clear()
      ..addAll(l.images.map(_PhotoDraft.existing));
    _amenities.addAll(l.amenities.map((a) => a.id));
    for (final r in l.houseRules) {
      if (ListingTemplates.suggestedRules.contains(r)) {
        _rules.add(r);
      } else {
        _customRuleList.add(r);
      }
    }
    _createdId = l.id;
  }

  /// Fill title / tagline / description unless the host already changed them.
  void _applyTemplate({bool force = false}) {
    final t = _template;
    if (force || !_titleEdited) _title.text = t.title;
    if (force || _tagline.text.isEmpty) _tagline.text = t.tagline;
    if (force || !_descriptionEdited) _description.text = t.description;
    if (force) {
      _titleEdited = false;
      _descriptionEdited = false;
    }
  }

  // ---------------- navigation ----------------

  String get _stepTitle {
    if (_editing && _step == 7) return 'Review and save';
    if (_editing && _step == 5) return 'Photos';
    return const [
      'What are you listing?',
      'Where is it?',
      'Confirm the details',
      'Title and description',
      'Set your price',
      'Add photos',
      'Amenities and rules',
      'Review and publish',
    ][_step];
  }

  String get _stepHint {
    if (_editing) {
      return const [
        'Only change this if the type of place is wrong.',
        '',
        'Update the address or room details only if they changed.',
        'Change the title or description only if needed.',
        'Change the price only if needed.',
        'Arrange your photos, add new ones, or remove any you no longer want.',
        'Only change amenities or rules if needed.',
        'Tap Change on a section. Nothing is saved until you tap Save changes.',
      ][_step];
    }
    return const [
      'Pick the type of place. We\u2019ll suggest the rest.',
      '',
      'Check the address and tell us about the space.',
      'We wrote this for you. Change anything you like.',
      'Choose a monthly rent. You can change it anytime.',
      'Good photos get more booking requests.',
      'Tap what applies. Everything here is optional.',
      'One last look before it goes for review.',
    ][_step];
  }

  /// Restore one section to the values it had when the editor opened.
  void _restoreSection(int step) {
    final l = widget.initial;
    if (l == null) return;
    switch (step) {
      case 0:
        _type = l.propertyType;
        _space = l.roomType;
        break;
      case 1:
        _lat = l.hasLocation ? l.latitude : null;
        _lng = l.hasLocation ? l.longitude : null;
        _address.text = l.address;
        break;
      case 2:
        _lat = l.hasLocation ? l.latitude : null;
        _lng = l.hasLocation ? l.longitude : null;
        _address.text = l.address;
        _area.text = l.area ?? '';
        _areaEdited = true;
        _bedrooms = l.bedrooms ?? 0;
        _beds = l.beds ?? 0;
        _bathrooms = (l.bathrooms ?? 0).round();
        _guests = l.maxGuests ?? 1;
        break;
      case 3:
        _title.text = l.title;
        _tagline.text = l.tagline ?? '';
        _description.text = l.description;
        _titleEdited = true;
        _descriptionEdited = true;
        break;
      case 4:
        _rent.text = l.rent == l.rent.roundToDouble()
            ? l.rent.round().toString()
            : l.rent.toString();
        _pricing = l.pricingType;
        final deposit = l.deposit ?? 0;
        _depositMonths =
            l.rent <= 0 ? 0 : (deposit / l.rent).round().clamp(0, 3).toInt();
        _minStay = l.minStayMonths ?? 1;
        break;
      case 5:
        _photos
          ..clear()
          ..addAll(l.images.map(_PhotoDraft.existing));
        break;
      case 6:
        _amenities
          ..clear()
          ..addAll(l.amenities.map((a) => a.id));
        _rules.clear();
        _customRuleList.clear();
        for (final r in l.houseRules) {
          if (ListingTemplates.suggestedRules.contains(r)) {
            _rules.add(r);
          } else {
            _customRuleList.add(r);
          }
        }
        _customRule.clear();
        break;
    }
  }

  /// Skip this edit step: restore its original values and move on.
  void _skipSection(int step) {
    if (!_editing) return;
    setState(() {
      _restoreSection(step);
      final next = _fromReview ? 7 : step + 1;
      _fromReview = false;
      _step = next;
    });
    _scrollTop();
  }

  void _openSection(int step) {
    setState(() {
      _fromReview = _editing;
      _step = step;
    });
    _scrollTop();
  }

  void _openReview() {
    setState(() {
      _fromReview = false;
      _step = 7;
    });
    _scrollTop();
  }

  void _scrollTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _next() {
    FocusScope.of(context).unfocus();
    switch (_step) {
      case 2:
        if (!_basicsKey.currentState!.validate()) return;
        _applyTemplate();
      case 3:
        if (!_textKey.currentState!.validate()) return;
      case 4:
        if (!_priceKey.currentState!.validate()) return;
      case 7:
        _publish();
        return;
    }
    if (_editing) {
      final next = _fromReview ? 7 : _step + 1;
      setState(() {
        _fromReview = false;
        _step = next;
      });
      _scrollTop();
    } else {
      _setStep(_step + 1);
    }
  }

  void _back() {
    if (_busy) return;
    if (_editing) {
      if (_fromReview && _step != 7) {
        setState(() {
          _fromReview = false;
          _step = 7;
        });
        _scrollTop();
        return;
      }
      if (_step == 0 || _step == 7) {
        context.pop();
      } else {
        _setStep(_step - 1);
      }
      return;
    }
    if (_step == 0) {
      context.pop();
    } else {
      _setStep(_step - 1);
    }
  }

  // ---------------- submit ----------------

  num get _rentValue => num.tryParse(_rent.text.trim()) ?? 0;

  List<String> get _newPhotoPaths => [
        for (final p in _photos)
          if (p.localPath != null) p.localPath!
      ];

  /// Whether the gallery differs from what the listing had when editing started.
  bool get _photosDirty {
    if (!_editing) return _photos.isNotEmpty;
    final original = widget.initial!.images;
    if (_photos.length != original.length) return true;
    for (var i = 0; i < _photos.length; i++) {
      final draft = _photos[i];
      if (draft.localPath != null) return true;
      if (draft.objectKey != (original[i].objectKey ?? original[i].imageUrl)) {
        return true;
      }
    }
    return false;
  }

  Future<void> _publish() async {
    setState(() {
      _busy = true;
      _busyLabel = _editing
          ? 'Saving your changes\u2026'
          : 'Creating your listing\u2026';
      _failure = null;
      _photosFailed = false;
    });

    final rules = [..._rules, ..._customRules];

    if (_editing) {
      final result = await ref.read(updateListingProvider)(
          widget.initial!.id,
          ListingUpdateParams(
            title: _title.text.trim(),
            description: _description.text.trim(),
            tagline: _tagline.text.trim(),
            rent: _rentValue,
            deposit: _depositMonths == 0 ? 0 : _rentValue * _depositMonths,
            address: _address.text.trim(),
            latitude: _lat,
            longitude: _lng,
            pricingType: _pricing,
            available: widget.initial!.available,
            maxGuests: _guests > 0 ? _guests : null,
            bedrooms: _bedrooms,
            beds: _beds,
            bathrooms: _bathrooms.toDouble(),
            propertyType: _type,
            roomType: _space,
            minStayMonths: _minStay,
            houseRules: rules,
            amenityIds: _amenities.toList(),
            area: _area.text.trim(),
          ));
      if (!mounted) return;
      switch (result) {
        case Success():
          if (_photosDirty) {
            await _syncEditedPhotos();
          } else {
            _finish('Listing updated.');
          }
        case Err(:final failure):
          setState(() {
            _busy = false;
            _failure = failure;
          });
      }
      return;
    }

    if (_createdId == null) {
      final result = await ref.read(createListingProvider)(ListingCreateParams(
        title: _title.text.trim(),
        description: _description.text.trim(),
        tagline: _tagline.text.trim().isEmpty ? null : _tagline.text.trim(),
        rent: _rentValue,
        deposit: _depositMonths == 0 ? null : _rentValue * _depositMonths,
        address: _address.text.trim(),
        latitude: _lat!,
        longitude: _lng!,
        pricingType: _pricing,
        propertyType: _type,
        roomType: _space,
        maxGuests: _guests > 0 ? _guests : null,
        bedrooms: _bedrooms,
        beds: _beds,
        bathrooms: _bathrooms.toDouble(),
        minStayMonths: _minStay,
        houseRules: rules,
        amenityIds: _amenities.toList(),
        area: _area.text.trim().isEmpty ? null : _area.text.trim(),
      ));
      if (!mounted) return;
      switch (result) {
        case Success(:final data):
          _createdId = data.id;
        case Err(:final failure):
          setState(() {
            _busy = false;
            _failure = failure;
          });
          return;
      }
    }

    final newPaths = _newPhotoPaths;
    if (newPaths.isNotEmpty) {
      setState(() => _busyLabel =
          'Uploading ${newPaths.length} photo${newPaths.length == 1 ? '' : 's'}\u2026');
      final upload =
          await ref.read(uploadListingImagesProvider)(_createdId!, newPaths);
      if (!mounted) return;
      if (upload is Err<List<ListingImage>>) {
        setState(() {
          _busy = false;
          _photosFailed = true;
          _failure = upload.failure;
        });
        return;
      }
    }
    _finish(newPaths.isEmpty
        ? 'Listing submitted for review.'
        : 'Listing and photos submitted for review.');
  }

  /// Upload any newly added files, then replace the gallery with the full
  /// ordered list so existing photos survive the backend sync.
  Future<void> _syncEditedPhotos() async {
    final listingId = widget.initial!.id;
    final newPaths = _newPhotoPaths;

    var newKeys = const <String>[];
    if (newPaths.isNotEmpty) {
      setState(() => _busyLabel =
          'Uploading ${newPaths.length} photo${newPaths.length == 1 ? '' : 's'}\u2026');
      final upload =
          await ref.read(uploadListingImageFilesProvider)(listingId, newPaths);
      if (!mounted) return;
      switch (upload) {
        case Success(:final data):
          newKeys = data;
        case Err(:final failure):
          setState(() {
            _busy = false;
            _photosFailed = true;
            _failure = failure;
          });
          return;
      }
    }

    final keys = <String>[];
    var next = 0;
    for (final photo in _photos) {
      if (photo.localPath != null) {
        if (next >= newKeys.length) {
          setState(() {
            _busy = false;
            _photosFailed = true;
            _failure = const Failure(
              type: FailureType.server,
              message:
                  'The uploaded photos could not be matched. Please try again.',
            );
          });
          return;
        }
        keys.add(newKeys[next++]);
      } else {
        final key = photo.objectKey;
        if (key == null || key.isEmpty) {
          setState(() {
            _busy = false;
            _photosFailed = true;
            _failure = const Failure(
              type: FailureType.validation,
              message:
                  'One of the existing photos could not be identified. Please remove it and try again.',
            );
          });
          return;
        }
        keys.add(key);
      }
    }

    setState(() => _busyLabel = 'Saving photos\u2026');
    final sync = await ref.read(syncListingImagesProvider)(listingId, keys);
    if (!mounted) return;
    switch (sync) {
      case Success():
        _finish('Listing and photos updated.');
      case Err(:final failure):
        setState(() {
          _busy = false;
          _photosFailed = true;
          _failure = failure;
        });
    }
  }

  void _finish(String message) {
    ref.invalidate(myListingsProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    if (_editing) {
      ref.invalidate(listingDetailProvider(widget.initial!.id));
      context.pop();
    } else {
      context.pushReplacement(AppRoutes.host);
    }
  }

  List<String> get _customRules => _customRuleList;
  final List<String> _customRuleList = [];

  // ---------------- photos ----------------

  Future<void> _pickPhotos() async {
    final picked =
        await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
    if (picked.isEmpty || !mounted) return;
    var skipped = 0;
    setState(() {
      for (final x in picked) {
        if (_photos.length >= _maxPhotos) {
          skipped++;
          continue;
        }
        if (imageContentType(x.path) == null) {
          skipped++;
          continue;
        }
        _photos.add(_PhotoDraft.local(x.path));
      }
    });
    if (skipped > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '$skipped photo${skipped == 1 ? ' was' : 's were'} skipped (max $_maxPhotos, JPG/PNG/WEBP only).'),
      ));
    }
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final mapStep = _step == 1;

    final atReview = _step == 7;
    return PopScope(
      canPop: (_editing ? (_step == 0 || atReview) : _step == 0) && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? 'Edit listing' : 'Add listing'),
          leading: IconButton(
            icon: Icon(
              (_editing ? (_step == 0 || atReview) : _step == 0)
                  ? Icons.close_rounded
                  : Icons.arrow_back_rounded,
            ),
            onPressed: _busy ? null : _back,
          ),
          actions: [
            if (_editing && !atReview)
              TextButton(
                onPressed: _busy ? null : _openReview,
                child: const Text('Review'),
              ),
          ],
          bottom: _editing
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: LinearProgressIndicator(
                      value: (_step + 1) / _stepCount, minHeight: 4),
                ),
        ),
        body: mapStep
            ? PinMapPicker(
                initial: _lat == null ? null : LatLng(_lat!, _lng!),
                confirmLabel:
                    _editing ? 'Use this location' : 'Confirm location',
                onSkip: _editing ? () => _skipSection(1) : null,
                searchHint: 'Search your school, landmark or street',
                onConfirm: (lat, lng, address) {
                  setState(() {
                    _lat = lat;
                    _lng = lng;
                    if (address != null && address.isNotEmpty) {
                      _address.text = address;
                      if (!_areaEdited) _area.text = publicArea(address);
                    }
                    _step = _editing ? 7 : 2;
                  });
                  _scrollTop();
                },
              )
            : Column(children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              _editing
                                  ? 'Editing listing'
                                  : 'Step ${_step + 1} of $_stepCount',
                              style: t.labelSmall),
                          const SizedBox(height: 6),
                          Text(_stepTitle, style: t.headlineLarge),
                          if (_stepHint.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(_stepHint, style: t.bodyLarge),
                          ],
                          const SizedBox(height: 22),
                          if (_failure != null) ...[
                            ErrorBanner(_photosFailed
                                ? _editing
                                    ? 'Your changes were saved, but the photos could not be updated. ${_failure!.displayMessage}'
                                    : 'Your listing was created, but the photos could not be uploaded. ${_failure!.displayMessage}'
                                : _failureText(_failure!)),
                            const SizedBox(height: 12),
                            if (_photosFailed)
                              Row(children: [
                                Expanded(
                                    child: AppButton(
                                        label: 'Retry upload',
                                        onPressed: _busy ? null : _publish)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: AppButton(
                                    label: 'Skip photos',
                                    variant: AppButtonVariant.secondary,
                                    onPressed: () => _finish(_editing
                                        ? 'Listing updated. Photos unchanged.'
                                        : 'Listing submitted. Add photos later.'),
                                  ),
                                ),
                              ]),
                            const SizedBox(height: 16),
                          ],
                          switch (_step) {
                            0 => _typeStep(p, t),
                            2 => _basicsStep(p, t),
                            3 => _textStep(p, t),
                            4 => _priceStep(p, t),
                            5 => _photosStep(p, t),
                            6 => _amenitiesStep(p, t),
                            _ => _reviewStep(p, t),
                          },
                        ]),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                      color: p.surface,
                      border: Border(top: BorderSide(color: p.line))),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: _editing
                          ? Row(
                              children: [
                                Expanded(
                                  child: AppButton(
                                    label: _step == 7 ? 'Cancel' : 'Skip',
                                    variant: AppButtonVariant.secondary,
                                    onPressed: _busy
                                        ? null
                                        : _step == 7
                                            ? () => context.pop()
                                            : () => _skipSection(_step),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: AppButton(
                                    label: _busy
                                        ? _busyLabel
                                        : switch (_step) {
                                            5 =>
                                              _fromReview ? 'Done' : 'Continue',
                                            7 => 'Save changes',
                                            _ =>
                                              _fromReview ? 'Done' : 'Continue',
                                          },
                                    loading: _busy,
                                    onPressed: _photosFailed ? null : _next,
                                  ),
                                ),
                              ],
                            )
                          : AppButton(
                              label: _busy
                                  ? _busyLabel
                                  : switch (_step) {
                                      5 => _photos.isNotEmpty
                                          ? 'Continue'
                                          : 'Skip for now',
                                      7 => 'Publish listing',
                                      _ => 'Continue',
                                    },
                              loading: _busy,
                              onPressed: _photosFailed ? null : _next,
                            ),
                    ),
                  ),
                ),
              ]),
      ),
    );
  }

  String _failureText(Failure f) => f.fieldErrors.isEmpty
      ? f.displayMessage
      : f.fieldErrors.map((e) => '${e.field}: ${e.message}').join('\n');

  // ---------------- step 0: type ----------------

  Widget _typeStep(AppPalette p, TextTheme t) {
    const captions = {
      PropertyType.room: 'A room in a house or building',
      PropertyType.flat: 'A flat on a floor',
      PropertyType.apartment: 'In an apartment building',
      PropertyType.house: 'A full house',
      PropertyType.shutter: 'A shop or office space',
    };
    const spaces = {
      RoomType.entirePlace: ('Entire place', 'Guests get the whole place'),
      RoomType.privateRoom: ('Private room', 'Own room, shared spaces'),
      RoomType.sharedRoom: ('Shared room', 'Share the room with others'),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final type in PropertyType.values) ...[
        _ChoiceTile(
          icon: propertyTypeIcon(type),
          title: type == PropertyType.house ? 'House' : type.label,
          caption: captions[type]!,
          selected: _type == type,
          onTap: () => setState(() {
            _type = type;
            if (!_editing) _applyDefaults();
          }),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 14),
      Text('What will guests get?', style: t.titleLarge),
      const SizedBox(height: 12),
      for (final s in RoomType.values) ...[
        _ChoiceTile(
          icon: Icons.meeting_room_outlined,
          title: spaces[s]!.$1,
          caption: spaces[s]!.$2,
          selected: _space == s,
          onTap: () => setState(() {
            _space = s;
            if (!_editing) _applyDefaults();
          }),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }

  // ---------------- step 2: address + basics ----------------

  Widget _basicsStep(AppPalette p, TextTheme t) {
    final hasRooms = _type != PropertyType.shutter;
    return Form(
      key: _basicsKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppTextField(
          label: 'Address',
          controller: _address,
          maxLines: 2,
          hint: 'Street, area, city',
          validator: (v) => Validators.required(v, 'Enter the address'),
          errorText: _failure?.errorFor('address'),
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Area shown to guests',
          controller: _area,
          hint: 'e.g. Kamalpokhari, Kathmandu',
          onChanged: (_) => _areaEdited = true,
          validator: (v) =>
              (v ?? '').length > 150 ? 'Keep it under 150 characters' : null,
          errorText: _failure?.errorFor('area'),
        ),
        const SizedBox(height: 4),
        Text(
            'Guests only see this area until their booking is paid. The exact address stays private.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _setStep(1),
            icon: const Icon(Icons.map_outlined, size: 18),
            label: const Text('Change on map'),
          ),
        ),
        if (hasRooms) ...[
          const SizedBox(height: 8),
          _Counter(
              label: 'Bedrooms',
              value: _bedrooms,
              min: 0,
              max: 20,
              onChanged: (v) => setState(() => _bedrooms = v)),
          _Counter(
              label: 'Beds',
              value: _beds,
              min: 0,
              max: 30,
              onChanged: (v) => setState(() => _beds = v)),
          _Counter(
              label: 'Bathrooms',
              value: _bathrooms,
              min: 0,
              max: 20,
              onChanged: (v) => setState(() => _bathrooms = v)),
          _Counter(
              label: 'Guests allowed',
              value: _guests,
              min: 1,
              max: 30,
              onChanged: (v) => setState(() => _guests = v)),
        ],
      ]),
    );
  }

  // ---------------- step 3: title + description ----------------

  Widget _textStep(AppPalette p, TextTheme t) {
    return Form(
      key: _textKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppTextField(
          label: 'Title',
          controller: _title,
          onChanged: (_) => _titleEdited = true,
          validator: (v) => Validators.required(v, 'Give your place a title'),
          errorText: _failure?.errorFor('title'),
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Short tagline (optional)',
          controller: _tagline,
          errorText: _failure?.errorFor('tagline'),
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Description',
          controller: _description,
          maxLines: 8,
          onChanged: (_) => _descriptionEdited = true,
          validator: (v) => Validators.required(v, 'Describe your place'),
          errorText: _failure?.errorFor('description'),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _applyTemplate(force: true)),
            icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
            label: const Text('Use our suggestion again'),
          ),
        ),
      ]),
    );
  }

  // ---------------- step 4: price ----------------

  Widget _priceStep(AppPalette p, TextTheme t) {
    final suggestions = ListingTemplates.of(_type, _space).rentSuggestions;
    return Form(
      key: _priceKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppTextField(
          label: 'Rent (Rs)',
          controller: _rent,
          keyboardType: TextInputType.number,
          hint: formatNumber(suggestions[1]),
          onChanged: (_) => setState(() {}),
          validator: (v) {
            final n = num.tryParse((v ?? '').trim());
            if (n == null || n <= 0) return 'Enter the rent';
            return null;
          },
          errorText: _failure?.errorFor('rent'),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in suggestions)
            FilterPill(
              label: formatRs(s),
              selected: _rentValue == s,
              onTap: () => setState(() => _rent.text = '$s'),
            ),
        ]),
        const SizedBox(height: 24),
        Text('Charged', style: t.labelMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final pt in PricingType.values)
            FilterPill(
              label: pt.unit.replaceFirst('/ ', 'per '),
              selected: _pricing == pt,
              onTap: () => setState(() => _pricing = pt),
            ),
        ]),
        const SizedBox(height: 24),
        Text('Security deposit', style: t.labelMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in const [0, 1, 2, 3])
            FilterPill(
              label: m == 0 ? 'None' : '$m month${m == 1 ? '' : 's'} rent',
              selected: _depositMonths == m,
              onTap: () => setState(() => _depositMonths = m),
            ),
        ]),
        if (_depositMonths > 0 && _rentValue > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Deposit: ${formatRs(_rentValue * _depositMonths)}',
                style: t.bodyMedium),
          ),
        const SizedBox(height: 24),
        Text('Minimum stay', style: t.labelMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in const [1, 3, 6, 12])
            FilterPill(
                label: '$m month${m == 1 ? '' : 's'}',
                selected: _minStay == m,
                onTap: () => setState(() => _minStay = m)),
        ]),
      ]),
    );
  }

  // ---------------- step 5: photos ----------------

  Widget _photosStep(AppPalette p, TextTheme t) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          if (_photos.length < _maxPhotos) _addPhotoTile(p, t),
          for (var i = 0; i < _photos.length; i++) _photoTile(p, t, i),
        ],
      ),
      const SizedBox(height: 16),
      Text(
        _photos.isEmpty
            ? 'You can add up to $_maxPhotos photos (JPG, PNG or WEBP). The first one is the cover. You can skip this and add photos later.'
            : '${_photos.length} of $_maxPhotos added.\nLong-press and drag to rearrange. The first photo is the cover.',
        style: t.bodyMedium,
      ),
    ]);
  }

  Widget _addPhotoTile(AppPalette p, TextTheme t) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _pickPhotos,
        child: Container(
          decoration: BoxDecoration(
            color: p.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.inputBorder),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add_photo_alternate_outlined, color: p.accent, size: 32),
            const SizedBox(height: 6),
            Text('Add photos', style: t.labelMedium?.copyWith(fontSize: 12)),
          ]),
        ),
      );

  Widget _photoImage(_PhotoDraft photo, AppPalette p) {
    final path = photo.localPath;
    return path != null
        ? Image.file(File(path), fit: BoxFit.cover)
        : CachedNetworkImage(
            imageUrl: resolveMediaUrl(photo.existing!.imageUrl),
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: p.surfaceAlt),
            errorWidget: (_, __, ___) => Container(
              color: p.surfaceAlt,
              alignment: Alignment.center,
              child: Icon(Icons.broken_image_outlined, color: p.muted),
            ),
          );
  }

  void _movePhoto(int from, int to) {
    if (from == to || from < 0 || from >= _photos.length) return;
    setState(() {
      final photo = _photos.removeAt(from);
      final index = to.clamp(0, _photos.length).toInt();
      _photos.insert(index, photo);
    });
  }

  Widget _photoTile(AppPalette p, TextTheme t, int i) {
    final photo = _photos[i];
    final tile = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(fit: StackFit.expand, children: [
        _photoImage(photo, p),
        if (i == 0)
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: p.ink.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999)),
              child: Text('Cover',
                  style:
                      t.labelMedium?.copyWith(fontSize: 11, color: p.canvas)),
            ),
          ),
        Positioned(
          right: 4,
          top: 4,
          child: GestureDetector(
            onTap: () => setState(() => _photos.removeAt(i)),
            child: const CircleAvatar(
                radius: 12,
                backgroundColor: Color(0xAA000000),
                child:
                    Icon(Icons.close_rounded, size: 16, color: Colors.white)),
          ),
        ),
        if (i != 0)
          Positioned(
            left: 4,
            top: 4,
            child: GestureDetector(
              onTap: () => setState(() {
                final cover = _photos.removeAt(i);
                _photos.insert(0, cover);
              }),
              child: const CircleAvatar(
                  radius: 12,
                  backgroundColor: Color(0xAA000000),
                  child: Icon(Icons.star_outline_rounded,
                      size: 16, color: Colors.white)),
            ),
          ),
      ]),
    );

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => details.data != i,
      onAcceptWithDetails: (details) => _movePhoto(details.data, i),
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        return LongPressDraggable<int>(
          data: i,
          feedback: Material(
            color: Colors.transparent,
            child: Opacity(
              opacity: 0.9,
              child: SizedBox(
                width: 104,
                height: 104,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _photoImage(photo, p),
                ),
              ),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: tile),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: highlighted
                  ? Border.all(color: p.accent, width: 2)
                  : Border.all(color: Colors.transparent, width: 2),
            ),
            child: tile,
          ),
        );
      },
    );
  }

  // ---------------- step 6: amenities + rules ----------------

  Widget _amenitiesStep(AppPalette p, TextTheme t) {
    final amenities = ref.watch(amenitiesProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Amenities', style: t.titleLarge),
      const SizedBox(height: 12),
      amenities.when(
        loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator())),
        error: (_, __) => Row(children: [
          Expanded(
              child: Text(
                  'Could not load amenities. You can continue without them.',
                  style: t.bodyMedium)),
          TextButton(
              onPressed: () => ref.invalidate(amenitiesProvider),
              child: const Text('Retry')),
        ]),
        data: (list) => list.isEmpty
            ? Text('No amenities available yet.', style: t.bodyMedium)
            : Wrap(spacing: 8, runSpacing: 8, children: [
                for (final a in list)
                  FilterPill(
                    label: a.name,
                    selected: _amenities.contains(a.id),
                    onTap: () => setState(() => _amenities.contains(a.id)
                        ? _amenities.remove(a.id)
                        : _amenities.add(a.id)),
                  ),
              ]),
      ),
      const SizedBox(height: 28),
      Text('House rules', style: t.titleLarge),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final r in ListingTemplates.suggestedRules)
          FilterPill(
            label: r,
            selected: _rules.contains(r),
            onTap: () => setState(
                () => _rules.contains(r) ? _rules.remove(r) : _rules.add(r)),
          ),
        for (final r in _customRuleList)
          InputChip(
            label: Text(r),
            onDeleted: () => setState(() => _customRuleList.remove(r)),
          ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _customRule,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _addCustomRule(),
            decoration: const InputDecoration(hintText: 'Add your own rule'),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
            onPressed: _addCustomRule, icon: const Icon(Icons.add_rounded)),
      ]),
    ]);
  }

  void _addCustomRule() {
    final text = _customRule.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _customRuleList.add(text);
      _customRule.clear();
    });
  }

  // ---------------- step 7: review ----------------

  Widget _reviewStep(AppPalette p, TextTheme t) {
    final amenityNames = ref
            .watch(amenitiesProvider)
            .valueOrNull
            ?.where((a) => _amenities.contains(a.id))
            .map((a) => a.name)
            .toList() ??
        const <String>[];
    final rules = [..._rules, ..._customRuleList];
    final action = _editing ? 'Change' : 'Edit';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _ReviewCard(
        title: 'Place',
        actionLabel: action,
        onEdit: () => _openSection(0),
        lines: [
          '${_type == PropertyType.house ? 'House' : _type.label} \u00b7 ${_space.label}',
        ],
      ),
      _ReviewCard(
        title: 'Location and details',
        actionLabel: action,
        onEdit: () => _openSection(2),
        lines: [
          _address.text.trim(),
          if (_area.text.trim().isNotEmpty) _area.text.trim(),
          if (_type != PropertyType.shutter)
            '$_bedrooms bedroom${_bedrooms == 1 ? '' : 's'}, $_beds bed${_beds == 1 ? '' : 's'}, $_bathrooms bath, up to $_guests guest${_guests == 1 ? '' : 's'}',
        ],
      ),
      _ReviewCard(
        title: 'Title and description',
        actionLabel: action,
        onEdit: () => _openSection(3),
        lines: [_title.text.trim(), _description.text.trim()],
        maxLines: 3,
      ),
      _ReviewCard(
        title: 'Price',
        actionLabel: action,
        onEdit: () => _openSection(4),
        lines: [
          '${formatRs(_rentValue)} ${_pricing.unit}',
          _depositMonths == 0
              ? 'No deposit'
              : 'Deposit ${formatRs(_rentValue * _depositMonths)}',
          'Minimum stay $_minStay month${_minStay == 1 ? '' : 's'}',
        ],
      ),
      _ReviewCard(
        title: 'Photos',
        actionLabel: action,
        onEdit: () => _openSection(5),
        lines: [
          _photos.isEmpty
              ? 'No photos yet (you can add them later)'
              : '${_photos.length} photo${_photos.length == 1 ? '' : 's'}, first one is the cover'
        ],
      ),
      _ReviewCard(
        title: 'Amenities and rules',
        actionLabel: action,
        onEdit: () => _openSection(6),
        lines: [
          amenityNames.isEmpty
              ? 'No amenities selected'
              : amenityNames.join(', '),
          rules.isEmpty ? 'No house rules' : rules.join(' \u00b7 '),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        _editing
            ? 'Tap Change on a section you want to update. Everything else stays as it is, and nothing is saved until you tap Save changes.'
            : 'Your listing is reviewed before it goes live. You\u2019ll see its status in My listings.',
        style: t.bodyMedium,
      ),
    ]);
  }
}

/// A photo already on the listing, or a new local file waiting to upload.
class _PhotoDraft {
  _PhotoDraft.existing(ListingImage this.existing) : localPath = null;
  _PhotoDraft.local(String this.localPath) : existing = null;

  final ListingImage? existing;
  final String? localPath;

  /// Storage key, falling back to the URL for legacy/mock images.
  String? get objectKey => existing?.objectKey ?? existing?.imageUrl;
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile(
      {required this.icon,
      required this.title,
      required this.caption,
      required this.selected,
      required this.onTap});
  final IconData icon;
  final String title;
  final String caption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected ? p.primarySoft : p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: selected ? p.accent : p.inputBorder,
            width: selected ? 1.6 : 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: selected ? p.surface : p.surfaceAlt,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: selected ? p.accent : p.ink),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.titleSmall),
                      Text(caption, style: t.bodySmall),
                    ]),
              ),
              Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? p.accent : p.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(
      {required this.label,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged});
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: t.titleSmall)),
        IconButton.outlined(
            onPressed: value <= min ? null : () => onChanged(value - 1),
            icon: const Icon(Icons.remove_rounded)),
        SizedBox(
            width: 44,
            child: Text('$value',
                textAlign: TextAlign.center, style: t.titleMedium)),
        IconButton.outlined(
            onPressed: value >= max ? null : () => onChanged(value + 1),
            icon: const Icon(Icons.add_rounded)),
      ]),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(
      {required this.title,
      required this.lines,
      required this.onEdit,
      this.maxLines,
      this.actionLabel = 'Edit'});
  final String title;
  final List<String> lines;
  final VoidCallback onEdit;
  final int? maxLines;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(title, style: t.titleSmall)),
          TextButton(onPressed: onEdit, child: Text(actionLabel)),
        ]),
        for (final l in lines.where((e) => e.isNotEmpty))
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 2),
            child: Text(l,
                style: t.bodyMedium,
                maxLines: maxLines,
                overflow: maxLines == null ? null : TextOverflow.ellipsis),
          ),
      ]),
    );
  }
}
