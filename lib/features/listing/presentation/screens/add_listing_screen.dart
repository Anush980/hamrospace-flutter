import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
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
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_templates.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/core/utils/image_pick.dart';
import 'package:latlong2/latlong.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/data/listing_draft_store.dart';

part 'add_listing_widgets.dart';

/// Airbnb-style host wizard: one calm, focused question per screen.
///
/// The data flow (providers, repository calls and the `POST /v1/listings`
/// payload) is unchanged from the previous wizard. Only the presentation and
/// step ordering were redesigned.
class AddListingScreen extends ConsumerStatefulWidget {
  const AddListingScreen({super.key, this.initial});

  /// When set, the wizard edits this listing instead of creating a new one.
  final ListingDetail? initial;

  @override
  ConsumerState<AddListingScreen> createState() => _AddListingScreenState();
}

enum _WizardStep { type, guestAccess, location, basics, amenities, photos, title, price, review }

class _AddListingScreenState extends ConsumerState<AddListingScreen> {
  static const _maxPhotos = 10;

  bool get _editing => widget.initial != null;

  final _basicsKey = GlobalKey<FormState>();
  final _textKey = GlobalKey<FormState>();
  final _priceKey = GlobalKey<FormState>();
  final _scroll = ScrollController();

  /// Index into [_steps]; never a hard-coded step number.
  int _step = 0;

  /// True while a section was opened from the review screen, so Done/Skip
  /// returns there instead of moving to the next wizard step.
  bool _fromReview = false;

  // type + purpose
  PropertyType _type = PropertyType.room;
  RoomType _space = RoomType.entirePlace;
  String? _listingTypeId;
  ListingPurpose _purpose = ListingPurpose.forRent;
  bool _guestAccessChosen = false;

  // location + basics
  double? _lat;
  double? _lng;
  final _address = TextEditingController();
  final _area = TextEditingController();
  bool _areaEdited = false;
  int _bedrooms = 0;
  int _beds = 0;
  int _bathrooms = 0;
  int _guests = 0;
  String _furnished = 'Unfurnished';
  final Map<String, Object> _specValues = {};
  final Map<String, TextEditingController> _specControllers = {};

  // generated text
  final _title = TextEditingController();
  final _tagline = TextEditingController();
  final _description = TextEditingController();
  bool _titleEdited = false;
  bool _descriptionEdited = false;
  bool _draftGenerated = false;

  // price + contact + booking mode
  final _rent = TextEditingController();
  PricingType? _pricing;
  BookingMode _bookingMode = BookingMode.direct;
  bool _bookingModeTouched = false;
  bool _negotiable = false;
  bool _isThirdParty = false;
  bool _thirdPartyTouched = false;
  bool _customHostContact = false;
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();
  final _contactWhatsapp = TextEditingController();
  int _depositMonths = 0;
  int _minStay = 3;

  // photos
  final List<_PhotoDraft> _photos = [];

  String _roadWidthUnit = 'ft';

  // amenities and rules
  final Set<String> _amenities = {};
  final Set<String> _rules = {};
  final _customRule = TextEditingController();
  final List<String> _customRuleList = [];

  // submit
  bool _busy = false;
  String _busyLabel = '';
  Failure? _failure;
  String? _createdId;
  String? _publishIdempotencyKey;
  bool _photosFailed = false;
  bool _allowPop = false;

  // local draft autosave
  bool _draftRestoring = false;
  bool _draftReady = false;
  String? _lastSavedDraft;
  String? _draftUserKey;

  ListingFormConfig? _formConfig;
  bool _removedTypeNotice = false;

  // ------------------------------------------------------------------ getters

  static const _roomSpecCodes = {
    'bedrooms',
    'bathrooms',
    'beds',
    'max_guests',
    'room_type',
  };

  List<_WizardStep> get _steps {
    final steps = <_WizardStep>[_WizardStep.type];
    if (_showGuestAccess) steps.add(_WizardStep.guestAccess);
    steps.addAll([
      _WizardStep.location,
      _WizardStep.basics,
      if (!_isLandLike) _WizardStep.amenities,
      _WizardStep.photos,
      _WizardStep.title,
      _WizardStep.price,
      _WizardStep.review,
    ]);
    return steps;
  }

  int get _safeStep => _step.clamp(0, _steps.length - 1);

  _WizardStep get _currentStep => _steps[_safeStep];

  /// Land-like UX is driven by the backend's specification codes, not by a
  /// hardcoded list of property types.
  bool get _isLandLike =>
      _configHas('land_area') || _configHas('land_unit');

  ListingTypeInfo? _typeById(String? id) {
    if (id == null) return null;
    final types = ref.read(listingTypesProvider).valueOrNull ?? const <ListingTypeInfo>[];
    for (final t in types) {
      if (t.id == id) return t;
    }
    return null;
  }

  bool get _showGuestAccess =>
      _configHas('room_type') && _purpose == ListingPurpose.forRent;

  bool _configHas(String code) =>
      _formConfig?.specifications.any((s) => s.code == code) ?? false;

  bool get _supportsRooms =>
      _configHas('bedrooms') ||
      _configHas('beds') ||
      _configHas('bathrooms') ||
      _configHas('furnished');

  bool get _supportsGuests => _configHas('max_guests');

  List<ListingPurpose> get _allowedPurposes =>
      _typeById(_listingTypeId)?.allowedPurposes ?? const [];

  List<BookingMode> get _allowedBookingModes {
    final cfg = _formConfig;
    if (cfg != null && cfg.listingType.allowedBookingModes.isNotEmpty) {
      return cfg.listingType.allowedBookingModes;
    }
    return _typeById(_listingTypeId)?.allowedBookingModes ?? const [];
  }

  void _reconcileRemovedType(AsyncValue<List<ListingTypeInfo>> typesAsync) {
    if (_editing || _listingTypeId == null) return;
    final types = typesAsync.valueOrNull;
    if (types == null || types.isEmpty) return;
    if (types.any((t) => t.id == _listingTypeId)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _listingTypeId = null;
        _removedTypeNotice = true;
        _step = 0;
      });
      _scheduleSave();
    });
  }

  /// One tile per backend listing type, using the backend's own code/name/icon.
  List<_TypeChoice> _typeChoices(List<ListingTypeInfo> source) => source
      .map((t) => _TypeChoice(
            key: t.code.toUpperCase(),
            label: t.name,
            icon: _iconFor(t.icon),
            types: [t],
            legacy: _legacyForCode(t.code),
          ))
      .toList();

  IconData _iconFor(String? icon) => switch (icon?.toLowerCase()) {
        'building' => Icons.apartment_rounded,
        'home' => Icons.home_outlined,
        'house' => Icons.home_outlined,
        'bed' => Icons.bed_outlined,
        'users' => Icons.groups_outlined,
        'map' => Icons.terrain_outlined,
        'store' => Icons.storefront_outlined,
        'package' => Icons.warehouse_outlined,
        _ => Icons.category_outlined,
      };

  PropertyType _legacyForCode(String code) => switch (code.toUpperCase()) {
        'FLAT_APARTMENT' => PropertyType.flat,
        'APARTMENT' => PropertyType.apartment,
        'FLAT' => PropertyType.flat,
        'ROOM' => PropertyType.room,
        'HOSTEL' => PropertyType.hostel,
        'HOUSE' => PropertyType.house,
        'LAND' => PropertyType.land,
        'SHUTTER' => PropertyType.shutter,
        'WAREHOUSE' => PropertyType.warehouse,
        'BUILDING' => PropertyType.building,
        _ => PropertyType.other,
      };

  String _typeCode(PropertyType t) => switch (t) {
        PropertyType.apartment => 'APARTMENT',
        PropertyType.flat => 'FLAT',
        PropertyType.room => 'ROOM',
        PropertyType.hostel => 'HOSTEL',
        PropertyType.house => 'HOUSE',
        PropertyType.land => 'LAND',
        PropertyType.shutter => 'SHUTTER',
        PropertyType.warehouse => 'WAREHOUSE',
        PropertyType.building => 'BUILDING',
        PropertyType.other => 'OTHER',
      };

  void _syncListingTypeId(List<ListingTypeInfo> types) {
    if (_listingTypeId == null) return;
    final match = types.where((t) => t.id == _listingTypeId).firstOrNull;
    // A stored id (e.g. an inactive/retired type on an existing listing) is
    // kept so its form config can still be resolved from the backend.
    if (match == null) return;
    if (!match.allowedPurposes.contains(_purpose) &&
        match.allowedPurposes.isNotEmpty) {
      _purpose = match.allowedPurposes.first;
    }
  }

  bool _hasTypeSpecificAnswers() {
    if (_editing) return false;
    return _area.text.trim().isNotEmpty ||
        _title.text.trim().isNotEmpty ||
        _description.text.trim().isNotEmpty ||
        _rent.text.trim().isNotEmpty ||
        _photos.isNotEmpty ||
        _amenities.isNotEmpty ||
        _specValues.isNotEmpty ||
        _specControllers.values.any((c) => c.text.trim().isNotEmpty);
  }

  void _applySelectedType(_TypeChoice choice) {
    final info = choice.types.first;
    final nextPurpose = info.allowedPurposes.contains(_purpose)
        ? _purpose
        : (info.allowedPurposes.isNotEmpty
            ? info.allowedPurposes.first
            : ListingPurpose.forRent);
    final changesCategory = _legacyForCode(info.code) != _type;

    void commit() {
      setState(() {
        _listingTypeId = info.id;
        _removedTypeNotice = false;
        _type = choice.legacy;
        _purpose = nextPurpose;
        // A room can never be an entire place.
        if (_type == PropertyType.room && _space == RoomType.entirePlace) {
          _space = RoomType.privateRoom;
        }
        if (changesCategory) {
          _specValues.removeWhere((k, _) => _roomSpecCodes.contains(k));
          for (final c in _specControllers.keys.toList()) {
            if (_roomSpecCodes.contains(c)) _specControllers.remove(c);
          }
        }
        if (!_editing) _applyDefaults(info);
        if (!_editing && _draftGenerated) _refreshGeneratedTextIfNotEdited();
      });
      _scheduleSave();
    }

    if (_hasTypeSpecificAnswers() && changesCategory) {
      showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Change the type?', style: Theme.of(ctx).textTheme.titleLarge),
          content: Text(
            'Some answers only apply to the old type and will be cleared. '
            'Your title and description are kept.',
            style: Theme.of(ctx).textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep current type'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Change type'),
            ),
          ],
        ),
      ).then((confirmed) {
        if (confirmed == true && mounted) commit();
      });
    } else {
      commit();
    }
  }

  Map<String, dynamic> _specificationsPayload() {
    final specs = <String, dynamic>{};
    void putNum(String code, num? value) {
      if (value == null) return;
      if (value is int && value <= 0) return;
      if (value is double && value <= 0) return;
      specs[code] = value;
    }

    final allowedCodes = _formConfig?.specifications.map((s) => s.code).toSet() ?? const <String>{};
    bool allowed(String code) => allowedCodes.contains(code);

    if (_supportsRooms) {
      if (_configHas('bedrooms')) putNum('bedrooms', _bedrooms);
      if (_configHas('bathrooms')) putNum('bathrooms', _bathrooms);
      if (_configHas('beds')) putNum('beds', _beds);
      if (_configHas('furnished')) {
        final furnished = (_specValues['furnished']?.toString().trim().isNotEmpty ?? false)
            ? _specValues['furnished'].toString().trim()
            : _furnished.trim();
        if (furnished.isNotEmpty) specs['furnished'] = furnished;
      }
    }
    if (_supportsGuests && allowed('max_guests')) {
      putNum('max_guests', _guests);
    }
    if (_showGuestAccess && allowed('room_type')) {
      final chosen = _specValues['room_type']?.toString();
      specs['room_type'] = (chosen != null && chosen.trim().isNotEmpty)
          ? chosen
          : _roomValueForSpace(_space);
    }

    // Config-backed fields (land area, road width, facing, floor, ...).
    for (final entry in _specValues.entries) {
      final code = entry.key;
      if (_roomSpecCodes.contains(code) || code == 'furnished') continue;
      if (!allowed(code)) continue;
      final value = entry.value;
      if (value is String && value.trim().isEmpty) continue;
      specs[code] = value;
    }
    for (final entry in _specControllers.entries) {
      final code = entry.key;
      if (_roomSpecCodes.contains(code) || code == 'furnished') continue;
      if (!allowed(code)) continue;
      final text = entry.value.text.trim();
      if (text.isEmpty) continue;
      var value = num.tryParse(text) ?? text;
      if (code == 'road_width_ft' && value is num && _roadWidthUnit == 'm') {
        value = double.parse((value * 3.28084).toStringAsFixed(2));
      }
      specs[code] = value;
    }
    if (_isLandLike &&
        specs.containsKey('land_area') &&
        !specs.containsKey('land_unit') &&
        allowed('land_unit')) {
      final unit = _specValues['land_unit']?.toString();
      if (unit != null && unit.isNotEmpty) specs['land_unit'] = unit;
    }
    return specs;
  }

  // ---------------------------------------------------------------- lifecycle

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null) {
      _applyDefaults();
      _draftUserKey = ref.read(currentUserKeyProvider);
      if (_draftUserKey == null || _draftUserKey!.isEmpty) {
        _draftReady = true;
      } else {
        _loadDraft();
      }
    } else {
      _prefill(initial);
      // Editing starts on the review screen: tap Change on a section to edit it.
      _step = _steps.indexOf(_WizardStep.review);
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
      _contactName,
      _contactPhone,
      _contactWhatsapp,
      _customRule,
      ..._specControllers.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String code) =>
      _specControllers.putIfAbsent(code, () => TextEditingController());

  String _specText(String code) =>
      _specControllers[code]?.text.trim() ??
      (_specValues[code]?.toString() ?? '');

  void _setSpec(String code, Object value) {
    setState(() => _specValues[code] = value);
    _scheduleSave();
  }

  void _setStep(int step) {
    setState(() => _step = step.clamp(0, _steps.length - 1));
    _saveDraft();
    _scrollTop();
  }

  void _applyDefaults([ListingTypeInfo? info]) {
    // Only safe defaults: booking mode + safe unit/furnishing/availability
    // values are filled from backend options when config loads. Never default
    // price, area, counts or location.
    _depositMonths = 0;
    final modes = info?.allowedBookingModes ?? _allowedBookingModes;
    if (modes.isNotEmpty && !modes.contains(_bookingMode)) {
      _bookingMode = modes.first;
    }
  }

  void _applyConfigSafeDefaults(ListingFormConfig? cfg) {
    if (cfg == null) return;
    for (final spec in cfg.specifications) {
      if (spec.options.isEmpty) continue;
      final isUnit = spec.code.endsWith('_unit') || spec.code == 'land_unit';
      final isFurnishing = spec.code == 'furnished';
      if (!isUnit && !isFurnishing) continue;
      if ((_specValues[spec.code]?.toString() ?? '').trim().isNotEmpty) continue;
      final preferred = isFurnishing
          ? (spec.options.where((o) => o.toLowerCase().contains('unfurnished')).firstOrNull ??
              spec.options.first)
          : spec.options.first;
      _specValues[spec.code] = preferred;
    }
    if ((_furnished.trim().isEmpty)) _furnished = 'Unfurnished';
  }

  void _prefill(ListingDetail l) {
    _type = l.propertyType;
    _space = l.roomType;
    _listingTypeId = l.listingType?.id;
    _purpose = l.purpose;
    _guestAccessChosen = true;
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
    _draftGenerated = true;
    _rent.text = l.rent == l.rent.roundToDouble()
        ? l.rent.round().toString()
        : l.rent.toString();
    _pricing = l.pricingType;
    _bookingMode = l.bookingMode ?? BookingMode.direct;
    _negotiable = l.negotiable;
    _isThirdParty = l.isThirdPartyListing ?? false;
    _contactName.text = l.contactInfo?.name ?? '';
    _contactPhone.text = l.contactInfo?.phoneNumber ?? '';
    _contactWhatsapp.text = l.contactInfo?.whatsappNumber ?? '';
    _customHostContact =
        !_isThirdParty && (l.contactInfo != null && !l.contactInfo!.isEmpty);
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
    for (final s in l.specifications) {
      final v = s.value;
      if (v == null) continue;
      if (s.code == 'furnished' && v is String) {
        _furnished = v;
        _specValues['furnished'] = v;
      } else if (s.code == 'room_type') {
        _space = RoomTypeLabel.fromCode(v) ?? _space;
      } else if (v is num) {
        _specControllers[s.code]?.text = v.toString();
        _specValues[s.code] = v.toString();
      } else if (v is String) {
        _specValues[s.code] = v;
      }
    }
    _createdId = l.id;
  }

  // ------------------------------------------------------------ generated text

  ({String title, String tagline, String description}) _buildDraft() {
    final area = _area.text.trim().isNotEmpty
        ? _area.text.trim().split(',').first.trim()
        : _address.text.trim().split(',').first.trim();
    final inArea = area.isEmpty ? '' : ' in $area';
    final verb = _purpose == ListingPurpose.forSale ? 'for sale' : 'for rent';

    final place = _typeById(_listingTypeId)?.name ?? _type.label;
    final access = _showGuestAccess ? ' \u00b7 ${_space.label}' : '';

    String title;
    if (_isLandLike) {
      final size = _specText('land_area');
      final unit = _specText('land_unit');
      title = '$place $verb'
          '${size.isNotEmpty ? ' \u00b7 $size${unit.isNotEmpty ? ' $unit' : ''}' : ''}'
          '$inArea';
    } else {
      final rooms = _supportsRooms && _bedrooms > 0 ? ' \u00b7 $_bedrooms bed' : '';
      title = '$place$access $verb$rooms$inArea';
    }
    if (title.length > 50) title = title.substring(0, 50).trimRight();

    final amenityNames = ref
            .read(amenitiesProvider)
            .valueOrNull
            ?.where((a) => _amenities.contains(a.id))
            .map((a) => a.name)
            .take(3)
            .toList() ??
        const <String>[];
    final offers = amenityNames.isEmpty ? '' : ' It offers ${amenityNames.join(', ')}.';
    final furniture = _supportsRooms && _furnished.trim().isNotEmpty
        ? ' It is $_furnished.'
        : '';
    final people = _supportsGuests && _guests > 0
        ? ' Suitable for up to $_guests guests.'
        : '';
    final landSpecs = _isLandLike
        ? [
            if (_specText('land_area').isNotEmpty)
              'Land area ${_specText('land_area')} ${_specText('land_unit')}'.trim(),
            if (_specText('road_width_ft').isNotEmpty)
              'Road width ${_specText('road_width_ft')} ft',
            if (_specText('facing').isNotEmpty) 'Facing ${_specText('facing')}',
          ].join('; ')
        : '';

    final description = StringBuffer('$place$access $verb$inArea. ');
    if (_isLandLike && landSpecs.isNotEmpty) {
      description.write('$landSpecs. ');
    } else {
      description.write(
          'A comfortable space with easy access to transport and daily essentials. ');
    }
    description
      ..write(offers)
      ..write(furniture)
      ..write(people)
      ..write(' Contact me to arrange a visit.');

    return (
      title: title,
      tagline: 'A great place in ${area.isEmpty ? 'a convenient area' : area}',
      description: description.toString(),
    );
  }

  /// Fill empty fields only. Called once when the title step is first reached.
  void _generateDraftIfNeeded() {
    if (_draftGenerated) return;
    _draftGenerated = true;
    final draft = _buildDraft();
    if (_title.text.trim().isEmpty && !_titleEdited) _title.text = draft.title;
    if (_description.text.trim().isEmpty && !_descriptionEdited) {
      _description.text = draft.description;
    }
    if (_tagline.text.isEmpty) _tagline.text = draft.tagline;
  }



  /// Refresh only fields the user has not edited by hand.
  void _refreshGeneratedTextIfNotEdited() {
    final draft = _buildDraft();
    if (!_titleEdited) _title.text = draft.title;
    if (!_descriptionEdited) _description.text = draft.description;
    _draftGenerated = true;
  }

  void _regenerateText() {
    final draft = _buildDraft();
    setState(() {
      _title.text = draft.title;
      _description.text = draft.description;
      _titleEdited = false;
      _descriptionEdited = false;
      _draftGenerated = true;
    });
    _scheduleSave();
  }

  void _applyPurpose(ListingPurpose next) {
    if (_purpose == next) return;
    setState(() {
      _purpose = next;
      final modes = _allowedBookingModes;
      if (modes.isNotEmpty && !modes.contains(_bookingMode)) {
        _bookingMode = modes.first;
      }
      if (_draftGenerated) _refreshGeneratedTextIfNotEdited();
    });
    _scheduleSave();
  }

  void _reconcileConfigValues(ListingFormConfig? cfg) {
    if (cfg == null || _editing) return;
    final allowedCodes = cfg.specifications.map((s) => s.code).toSet();
    final allowedAmenities = cfg.amenities.toSet();
    final changed = _specValues.keys.any((k) => !allowedCodes.contains(k)) ||
        _specControllers.keys.any((k) => !allowedCodes.contains(k)) ||
        (allowedAmenities.isNotEmpty &&
            _amenities.any((id) => !allowedAmenities.contains(id)));
    if (!changed) return;
    _specValues.removeWhere((k, _) => !allowedCodes.contains(k));
    for (final key in _specControllers.keys.where((k) => !allowedCodes.contains(k)).toList()) {
      _specControllers.remove(key)?.dispose();
    }
    if (allowedAmenities.isNotEmpty) {
      _amenities.removeWhere((id) => !allowedAmenities.contains(id));
    }
    _scheduleSave();
  }

  // --------------------------------------------------------------- navigation

  String get _stepTitle => switch (_currentStep) {
        _WizardStep.type => 'Which of these best describes your place?',
        _WizardStep.guestAccess => 'What will guests have?',
        _WizardStep.location => 'Where is it?',
        _WizardStep.basics =>
          _isLandLike ? 'Tell us about the land' : 'Share some basics',
        _WizardStep.amenities => 'What does your place offer?',
        _WizardStep.photos => 'Add some photos',
        _WizardStep.title => "Let's give it a title",
        _WizardStep.price => 'Price and terms',
        _WizardStep.review => _editing ? 'Review and save' : 'Review and publish',
      };

  String get _stepHint => switch (_currentStep) {
        _WizardStep.type => 'Pick one. You can change it later.',
        _WizardStep.guestAccess => _type == PropertyType.room
            ? 'Is it their own room, or shared with others?'
            : 'How much of the place will guests get?',
        _WizardStep.location => '',
        _WizardStep.basics =>
          _isLandLike ? 'Road access and size help buyers decide.' : 'A few details make your listing easier to find.',
        _WizardStep.amenities => 'You can add more after you publish.',
        _WizardStep.photos => 'Add photos. The first one is your cover.',
        _WizardStep.title => 'We drafted this from your answers. Make it yours.',
        _WizardStep.price => 'Set a fair price and choose how guests book.',
        _WizardStep.review => _editing
            ? 'Tap Change on a section. Nothing is saved until you tap Save changes.'
            : 'Submitting sends your listing for admin approval.',
      };

  bool get _canContinue {
    if (_busy || _photosFailed) return false;
    switch (_currentStep) {
      case _WizardStep.type:
        return _listingTypeId != null;
      case _WizardStep.guestAccess:
        return _guestAccessChosen;
      case _WizardStep.location:
        return _locationReady;
      case _WizardStep.amenities:
        return true;
      case _WizardStep.basics:
        return _missingRequiredBasics().isEmpty;
      case _WizardStep.photos:
        return _photos.isNotEmpty;
      case _WizardStep.title:
        final title = _title.text.trim();
        return title.isNotEmpty && title.length <= 50 && _description.text.trim().isNotEmpty;
      case _WizardStep.price:
        return _rentValue > 0 && _pricing != null;
      case _WizardStep.review:
        return true;
    }
  }

  String? get _blockingHint => switch (_currentStep) {
        _WizardStep.type => _listingTypeId == null ? 'Choose a type to continue.' : null,
        _WizardStep.guestAccess =>
          _guestAccessChosen ? null : 'Choose what guests will have.',
        _WizardStep.location => _locationReady
            ? null
            : 'Set the map pin and enter the address to continue.',
        _WizardStep.basics => _basicsBlockingHint(),
        _WizardStep.photos => _photoBlockingHint,
        _WizardStep.title => _titleBlockingHint,
        _WizardStep.price => _rentValue <= 0
            ? 'Enter a price to continue.'
            : (_pricing == null ? 'Select a price unit to continue.' : null),
        _ => null,
      };

  bool get _locationReady =>
      _lat != null && _lng != null && _address.text.trim().isNotEmpty;

  List<String> _missingRequiredBasics() {
    final specs = _formConfig?.specifications ?? const <FormSpecification>[];
    final missing = <String>[];
    for (final spec in specs) {
      if (!spec.required) continue;
      if (spec.code == 'room_type' || spec.code == 'negotiable') continue;
      if (spec.code == 'land_unit') continue;
      if (const {'bedrooms', 'beds', 'bathrooms', 'max_guests'}.contains(spec.code)) {
        final value = switch (spec.code) {
          'bedrooms' => _bedrooms,
          'beds' => _beds,
          'bathrooms' => _bathrooms,
          'max_guests' => _guests,
          _ => 0,
        };
        if (value <= 0) missing.add(spec.name);
        continue;
      }
      if (spec.code == 'floor') {
        if (_specText('floor').isEmpty) missing.add(spec.name);
        continue;
      }
      if (spec.code == 'furnished') {
        if (_furnished.trim().isEmpty) missing.add(spec.name);
        continue;
      }
      final value = _specValues[spec.code]?.toString().trim() ??
          _specControllers[spec.code]?.text.trim() ??
          '';
      if (value.isEmpty) {
        missing.add(spec.name);
      } else if (spec.inputType == SpecInputType.number && num.tryParse(value) == null) {
        missing.add('${spec.name} (enter a number)');
      }
    }
    return missing;
  }

  String? _basicsBlockingHint() {
    final missing = _missingRequiredBasics();
    if (missing.isEmpty) return null;
    return 'Complete required fields: ${missing.join(', ')}.';
  }

  String? get _photoBlockingHint =>
      _photos.isEmpty ? 'Add at least one photo to continue.' : null;

  String? get _titleBlockingHint {
    final title = _title.text.trim();
    if (title.isEmpty) return 'Add a title to continue.';
    if (title.length > 50) return 'Keep the title under 50 characters.';
    if (_description.text.trim().isEmpty) return 'Add a description to continue.';
    return null;
  }

  void _advanceOne() {
    if (_editing && _fromReview) {
      _openReview();
      return;
    }
    final i = _safeStep;
    if (i >= _steps.length - 1) return;
    final next = _steps[i + 1];
    if (!_editing && next == _WizardStep.title) _generateDraftIfNeeded();
    setState(() {
      _fromReview = false;
      _step = i + 1;
    });
    _saveDraft();
    _scrollTop();
  }

  void _next() {
    if (!_canContinue) {
      setState(() {});
      return;
    }
    FocusScope.of(context).unfocus();
    switch (_currentStep) {
      case _WizardStep.basics:
        if (!_basicsKey.currentState!.validate()) return;
      case _WizardStep.title:
        if (!_textKey.currentState!.validate()) return;
      case _WizardStep.price:
        if (!_priceKey.currentState!.validate()) return;
      case _WizardStep.review:
        _publish();
        return;
      default:
        break;
    }
    _advanceOne();
  }



  void _close({String fallback = AppRoutes.explore}) {
    if (!mounted) return;
    if (_allowPop) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(fallback);
      }
      return;
    }
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(fallback);
      }
    });
  }

  void _requestClose() {
    if (_busy) return;
    if (_editing || _safeStep == 0 || _currentStep == _WizardStep.review) {
      _close();
      return;
    }
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Discard this listing?', style: Theme.of(ctx).textTheme.titleLarge),
        content: Text(
          'Your progress is saved on this device. Discard this draft and close the wizard?',
          style: Theme.of(ctx).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    ).then((discard) async {
      if (discard != true || !mounted) return;
      _lastSavedDraft = null;
      await _clearDraft();
      if (mounted) _close();
    });
  }

  void _back() {
    if (_busy) return;
    if (_editing) {
      if (_fromReview && _currentStep != _WizardStep.review) {
        _openReview();
        return;
      }
      if (_safeStep == 0 || _currentStep == _WizardStep.review) {
        _close();
      } else {
        _setStep(_safeStep - 1);
      }
      return;
    }
    if (_safeStep == 0) {
      _close();
    } else {
      _setStep(_safeStep - 1);
    }
  }

  void _restoreSection(_WizardStep step) {
    final l = widget.initial;
    if (l == null) return;
    switch (step) {
      case _WizardStep.type:
        _type = l.propertyType;
        _space = l.roomType;
        _listingTypeId = l.listingType?.id;
        _purpose = l.purpose;
      case _WizardStep.location:
        _lat = l.hasLocation ? l.latitude : null;
        _lng = l.hasLocation ? l.longitude : null;
        _address.text = l.address;
      case _WizardStep.basics:
        _lat = l.hasLocation ? l.latitude : null;
        _lng = l.hasLocation ? l.longitude : null;
        _address.text = l.address;
        _area.text = l.area ?? '';
        _areaEdited = true;
        _bedrooms = l.bedrooms ?? 0;
        _beds = l.beds ?? 0;
        _bathrooms = (l.bathrooms ?? 0).round();
        _guests = l.maxGuests ?? 1;
      case _WizardStep.title:
        _title.text = l.title;
        _tagline.text = l.tagline ?? '';
        _description.text = l.description;
        _titleEdited = true;
        _descriptionEdited = true;
      case _WizardStep.price:
        _rent.text = l.rent == l.rent.roundToDouble()
            ? l.rent.round().toString()
            : l.rent.toString();
        _pricing = l.pricingType;
        _bookingMode = l.bookingMode ?? BookingMode.direct;
        _negotiable = l.negotiable;
        _bookingModeTouched = false;
        _isThirdParty = l.isThirdPartyListing ?? false;
        _thirdPartyTouched = false;
        _contactName.text = l.contactInfo?.name ?? '';
        _contactPhone.text = l.contactInfo?.phoneNumber ?? '';
        _contactWhatsapp.text = l.contactInfo?.whatsappNumber ?? '';
        _customHostContact =
            !_isThirdParty && (l.contactInfo != null && !l.contactInfo!.isEmpty);
        final deposit = l.deposit ?? 0;
        _depositMonths =
            l.rent <= 0 ? 0 : (deposit / l.rent).round().clamp(0, 3).toInt();
        _minStay = l.minStayMonths ?? 1;
      case _WizardStep.photos:
        _photos
          ..clear()
          ..addAll(l.images.map(_PhotoDraft.existing));
      case _WizardStep.amenities:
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
      default:
        break;
    }
  }

  void _skipSection(_WizardStep step) {
    if (!_editing) return;
    setState(() {
      _restoreSection(step);
      final i = _steps.indexOf(step);
      _step = _fromReview || i < 0 || i + 1 >= _steps.length
          ? _steps.indexOf(_WizardStep.review)
          : i + 1;
      _fromReview = false;
    });
    _scrollTop();
  }

  void _openSection(_WizardStep step) {
    var i = _steps.indexOf(step);
    if (i < 0 && step == _WizardStep.guestAccess) i = _steps.indexOf(_WizardStep.basics);
    if (i < 0) i = _steps.indexOf(_WizardStep.review);
    setState(() {
      _fromReview = _editing;
      _step = i;
    });
    _scrollTop();
  }

  void _openReview() {
    setState(() {
      _fromReview = false;
      _step = _steps.indexOf(_WizardStep.review);
    });
    _scrollTop();
  }

  void _scrollTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  // ------------------------------------------------------------------ submit

  num get _rentValue => num.tryParse(_rent.text.trim()) ?? 0;

  List<String> get _newPhotoPaths => [
        for (final p in _photos)
          if (p.localPath != null) p.localPath!
      ];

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

  ListingContactInfo? _contactInfoForSubmit() {
    final name = _contactName.text.trim();
    final phone = _contactPhone.text.trim();
    final whatsapp = _contactWhatsapp.text.trim();
    if (name.isEmpty && phone.isEmpty && whatsapp.isEmpty) return null;
    if (_isThirdParty) {
      return ListingContactInfo(
        name: name.isEmpty ? null : name,
        phoneNumber: phone.isEmpty ? null : phone,
        whatsappNumber: whatsapp.isEmpty ? null : whatsapp,
      );
    }
    // Myself uses profile contact. Only send manual contact when profile has no
    // contact yet (new listing flow requires it).
    final profile = ref.read(myProfileProvider).valueOrNull;
    final hasProfileContact = profile != null &&
        (profile.fullName ?? '').trim().isNotEmpty &&
        (profile.phoneNumber ?? '').trim().isNotEmpty;
    if (hasProfileContact) return null;
    return ListingContactInfo(
      name: name.isEmpty ? null : name,
      phoneNumber: phone.isEmpty ? null : phone,
      whatsappNumber: whatsapp.isEmpty ? null : whatsapp,
    );
  }

  Future<void> _publish() async {
    if (_busy) return;
    if (_address.text.trim().isEmpty) {
      setState(() {
        _failure = const Failure(
          type: FailureType.validation,
          message: 'Address is required. Enter it on the map step.',
        );
      });
      return;
    }
    if (!_editing && (_lat == null || _lng == null)) {
      setState(() {
        _failure = const Failure(
          type: FailureType.validation,
          message: 'Pick the location on the map before submitting.',
        );
      });
      return;
    }
    if (_photos.isEmpty) {
      setState(() {
        _failure = const Failure(
          type: FailureType.validation,
          message: 'At least one photo is required.',
        );
      });
      return;
    }
    setState(() {
      _busy = true;
      _busyLabel = _editing
          ? 'Saving your changes\u2026'
          : 'Submitting your listing\u2026';
      _failure = null;
      _photosFailed = false;
    });

    final rules = [..._rules, ..._customRules];
    final contactInfo = _contactInfoForSubmit();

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
            pricingType: _pricing ?? PricingType.perMonth,
            available: widget.initial!.available,
            maxGuests: _guests > 0 ? _guests : null,
            bedrooms: _bedrooms,
            beds: _beds,
            bathrooms: _bathrooms.toDouble(),
            propertyType: _type,
            roomType: _space,
            listingTypeId: _listingTypeId,
            purpose: _purpose,
            specifications: _specificationsPayload(),
            minStayMonths: _minStay,
            houseRules: rules,
            amenityIds: _amenities.toList(),
            area: _area.text.trim(),
            bookingMode: _bookingMode,
            negotiable: _negotiable,
            isThirdPartyListing:
                (_thirdPartyTouched || widget.initial!.isThirdPartyListing != null)
                    ? _isThirdParty
                    : null,
            contactInfo: contactInfo,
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
      _publishIdempotencyKey ??= _newIdempotencyKey();
      final key = _publishIdempotencyKey!;
      final result = await ref.read(createListingProvider)(ListingCreateParams(
        title: _title.text.trim(),
        description: _description.text.trim(),
        tagline: _tagline.text.trim().isEmpty ? null : _tagline.text.trim(),
        rent: _rentValue,
        deposit: _depositMonths == 0 ? null : _rentValue * _depositMonths,
        address: _address.text.trim(),
        latitude: _lat!,
        longitude: _lng!,
        pricingType: _pricing ?? PricingType.perMonth,
        propertyType: _type,
        roomType: _space,
        listingTypeId: _listingTypeId,
        purpose: _purpose,
        specifications: _specificationsPayload(),
        maxGuests: _guests > 0 ? _guests : null,
        bedrooms: _bedrooms,
        beds: _beds,
        bathrooms: _bathrooms.toDouble(),
        minStayMonths: _minStay,
        houseRules: rules,
        amenityIds: _amenities.toList(),
        area: _area.text.trim().isEmpty ? null : _area.text.trim(),
        bookingMode: _bookingMode,
        negotiable: _negotiable,
        isThirdPartyListing: _isThirdParty,
        contactInfo: contactInfo,
        idempotencyKey: key,
      ));
      if (!mounted) return;
      switch (result) {
        case Success(:final data):
          _createdId = data.id;
        case Err(:final failure):
          final recoveredId = await _recoverExistingByIdempotencyKey(key, failure);
          if (recoveredId == null) return;
          _createdId = recoveredId;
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

  String _newIdempotencyKey() =>
      'draft-${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 32)}';

  Future<String?> _recoverExistingByIdempotencyKey(
      String key, Failure failure) async {
    final isConflict = failure.type == FailureType.conflict || failure.statusCode == 409;
    if (isConflict) {
      final existing = await _findListingByIdempotencyKey(key);
      if (existing != null) {
        final update = await ref.read(updateListingProvider)(
          existing.id,
          _updateParamsForRecoveredListing(),
        );
        if (!mounted) return null;
        if (update is Err<ListingDetail>) {
          setState(() {
            _busy = false;
            _failure = update.failure;
          });
          return null;
        }
        return existing.id;
      }
    }
    setState(() {
      _busy = false;
      _failure = failure;
    });
    return null;
  }

  Future<ListingSummary?> _findListingByIdempotencyKey(String key) async {
    final repo = ref.read(listingRepositoryProvider);
    for (var page = 0; page < 5; page++) {
      final result = await repo.myListings(
        ListingFilter.empty,
        PageRequest(page: page, size: 50),
      );
      final items = result.fold((_) => const <ListingSummary>[], (p) => p.items);
      for (final item in items) {
        if (item.idempotencyKey == key) return item;
      }
      if (items.length < 50) break;
    }
    return null;
  }

  ListingUpdateParams _updateParamsForRecoveredListing() {
    final rules = [..._rules, ..._customRules];
    return ListingUpdateParams(
      title: _title.text.trim(),
      description: _description.text.trim(),
      tagline: _tagline.text.trim(),
      rent: _rentValue,
      deposit: _depositMonths == 0 ? 0 : _rentValue * _depositMonths,
      address: _address.text.trim(),
      latitude: _lat,
      longitude: _lng,
      pricingType: _pricing ?? PricingType.perMonth,
      available: true,
      maxGuests: _guests > 0 ? _guests : null,
      bedrooms: _bedrooms,
      beds: _beds,
      bathrooms: _bathrooms.toDouble(),
      propertyType: _type,
      roomType: _space,
      listingTypeId: _listingTypeId,
      purpose: _purpose,
      specifications: _specificationsPayload(),
      minStayMonths: _minStay,
      houseRules: rules,
      amenityIds: _amenities.toList(),
      area: _area.text.trim(),
      bookingMode: _bookingMode,
      negotiable: _negotiable,
      isThirdPartyListing: _isThirdParty,
      contactInfo: _contactInfoForSubmit(),
    );
  }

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

  Future<void> _finish(String message) async {
    await _clearDraft();
    if (!mounted) return;
    ref.invalidate(myListingsProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    if (_editing) {
      ref.invalidate(listingDetailProvider(widget.initial!.id));
      _close(fallback: AppRoutes.host);
    } else {
      context.pushReplacement(AppRoutes.host);
    }
  }

  // ----------------------------------------------------------------- draft IO

  Map<String, dynamic> _draftJson() => {
        'type': _typeCode(_type),
        'listingTypeId': _listingTypeId,
        'purpose': _purpose.name,
        'space': _space.name,
        'roomTypeValue': _specValues['room_type'],
        'lat': _lat,
        'lng': _lng,
        'address': _address.text,
        'area': _area.text,
        'areaEdited': _areaEdited,
        'bedrooms': _bedrooms,
        'beds': _beds,
        'bathrooms': _bathrooms,
        'guests': _guests,
        'furnished': _furnished,
        'tagline': _tagline.text,
        'title': _title.text,
        'titleEdited': _titleEdited,
        'description': _description.text,
        'descriptionEdited': _descriptionEdited,
        'rent': _rent.text,
        'pricing': _pricing?.name,
        'bookingMode': _bookingMode.name,
        'bookingModeTouched': _bookingModeTouched,
        'negotiable': _negotiable,
        'isThirdParty': _isThirdParty,
        'thirdPartyTouched': _thirdPartyTouched,
        'customHostContact': _customHostContact,
        'contactName': _contactName.text,
        'contactPhone': _contactPhone.text,
        'contactWhatsapp': _contactWhatsapp.text,
        'minStay': _minStay,
        'depositMonths': _depositMonths,
        'amenities': _amenities.toList(),
        'rules': _rules.toList(),
        'customRules': _customRuleList,
        'specValues': _specValues,
        'specTexts': {
          for (final e in _specControllers.entries) e.key: e.value.text
        },
        'roadWidthUnit': _roadWidthUnit,
        'photos': [
          for (final p in _photos)
            if (p.localPath != null) p.localPath!,
        ],
        'step': _safeStep,
        'idempotencyKey': _publishIdempotencyKey,
      };

  Future<void> _saveDraft() async {
    if (!_draftReady || _draftRestoring || _editing || _allowPop) return;
    final userKey = _draftUserKey;
    if (userKey == null || userKey.isEmpty) return;
    final json = _draftJson();
    final encoded = jsonEncode(json);
    if (encoded == _lastSavedDraft) return;
    _lastSavedDraft = encoded;
    await ref.read(listingDraftStoreProvider).save(userKey, json);
  }

  void _scheduleSave() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _saveDraft();
    });
  }

  Future<void> _clearDraft() async {
    _lastSavedDraft = null;
    _draftReady = false;
    final userKey = _draftUserKey;
    if (userKey == null || userKey.isEmpty) return;
    await ref.read(listingDraftStoreProvider).discard(userKey);
  }

  Future<void> _loadDraft() async {
    final userKey = _draftUserKey;
    if (userKey == null || userKey.isEmpty) return;
    final saved = await ref.read(listingDraftStoreProvider).load(userKey);
    if (!mounted) return;
    if (saved == null) {
      _draftReady = true;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _promptSavedDraft(saved);
    });
  }

  Future<void> _promptSavedDraft(Map<String, dynamic> saved) async {
    if (!mounted) return;
    final continueDraft = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Saved draft', style: Theme.of(ctx).textTheme.titleLarge),
        content: Text(
          'You have a saved listing draft. Continue where you left off or start a new listing?',
          style: Theme.of(ctx).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            key: const Key('draft-start-new'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Start new'),
          ),
          FilledButton(
            key: const Key('draft-continue'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Continue draft'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (continueDraft == true) {
      _restoreDraft(saved);
      return;
    }
    if (continueDraft == false) {
      final deleteDraft = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Start a new listing?', style: Theme.of(ctx).textTheme.titleLarge),
          content: Text(
            'The saved draft and its copied photos will be deleted.',
            style: Theme.of(ctx).textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              key: const Key('draft-keep'),
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep draft'),
            ),
            FilledButton(
              key: const Key('draft-delete'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Delete draft'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (deleteDraft == true) {
        await _clearDraft();
        if (mounted) {
          _draftReady = true;
          _restoreFreshState();
        }
      } else if (mounted) {
        _promptSavedDraft(saved);
      }
    }
  }

  void _restoreFreshState() {
    setState(() {
      _listingTypeId = null;
      _purpose = ListingPurpose.forRent;
      _space = RoomType.entirePlace;
      _guestAccessChosen = false;
      _lat = null;
      _lng = null;
      _address.clear();
      _area.clear();
      _areaEdited = false;
      _bedrooms = 0;
      _beds = 0;
      _bathrooms = 0;
      _guests = 0;
      _furnished = 'Unfurnished';
      _specValues.clear();
      for (final c in _specControllers.values) {
        c.clear();
      }
      _title.clear();
      _tagline.clear();
      _description.clear();
      _titleEdited = false;
      _descriptionEdited = false;
      _draftGenerated = false;
      _rent.clear();
      _pricing = null;
      _bookingModeTouched = false;
      _negotiable = false;
      _isThirdParty = false;
      _thirdPartyTouched = false;
      _customHostContact = false;
      _contactName.clear();
      _contactPhone.clear();
      _contactWhatsapp.clear();
      _depositMonths = 0;
      _minStay = 0;
      _photos.clear();
      _amenities.clear();
      _rules.clear();
      _customRuleList.clear();
      _publishIdempotencyKey = null;
      _createdId = null;
      _step = 0;
      _failure = null;
    });
    _scheduleSave();
  }

  void _restoreDraft(Map<String, dynamic> m) {
    _draftRestoring = true;
    setState(() {
      _type = _legacyForCode('${m['type'] ?? ''}');
      _listingTypeId = m['listingTypeId'] as String?;
      _purpose = ListingPurpose.values.firstWhere(
        (p) => p.name == m['purpose'],
        orElse: () => ListingPurpose.forRent,
      );
      _space = RoomType.values.firstWhere(
        (s) => s.name == m['space'],
        orElse: () => RoomType.entirePlace,
      );
      _guestAccessChosen = m['roomTypeValue'] != null;
      _lat = (m['lat'] as num?)?.toDouble();
      _lng = (m['lng'] as num?)?.toDouble();
      _address.text = '${m['address'] ?? ''}';
      _area.text = '${m['area'] ?? ''}';
      _areaEdited = m['areaEdited'] == true || _area.text.isNotEmpty;
      _bedrooms = (m['bedrooms'] as num?)?.toInt() ?? 0;
      _beds = (m['beds'] as num?)?.toInt() ?? 0;
      _bathrooms = (m['bathrooms'] as num?)?.toInt() ?? 0;
      _guests = (m['guests'] as num?)?.toInt() ?? 0;
      _furnished = '${m['furnished'] ?? 'Unfurnished'}';
      _tagline.text = '${m['tagline'] ?? ''}';
      _title.text = '${m['title'] ?? ''}';
      _titleEdited = m['titleEdited'] == true;
      _description.text = '${m['description'] ?? ''}';
      _descriptionEdited = m['descriptionEdited'] == true;
      _draftGenerated = _title.text.isNotEmpty || _description.text.isNotEmpty;
      _rent.text = '${m['rent'] ?? ''}';
      if (m['pricing'] is String) {
        _pricing = PricingType.values.where((p) => p.name == m['pricing']).firstOrNull;
      } else {
        _pricing = null;
      }
      _bookingMode = BookingMode.values.firstWhere(
        (b) => b.name == m['bookingMode'],
        orElse: () => BookingMode.direct,
      );
      _bookingModeTouched = m['bookingModeTouched'] == true;
      _negotiable = m['negotiable'] == true;
      _isThirdParty = m['isThirdParty'] == true;
      _thirdPartyTouched = m['thirdPartyTouched'] == true;
      _customHostContact = m['customHostContact'] == true;
      _contactName.text = '${m['contactName'] ?? ''}';
      _contactPhone.text = '${m['contactPhone'] ?? ''}';
      _contactWhatsapp.text = '${m['contactWhatsapp'] ?? ''}';
      _minStay = (m['minStay'] as num?)?.toInt() ?? 0;
      _depositMonths = (m['depositMonths'] as num?)?.toInt() ?? 0;
      _amenities
        ..clear()
        ..addAll((m['amenities'] as List? ?? const []).map((e) => '$e'));
      _rules
        ..clear()
        ..addAll((m['rules'] as List? ?? const []).map((e) => '$e'));
      _customRuleList
        ..clear()
        ..addAll((m['customRules'] as List? ?? const []).map((e) => '$e'));
      _specValues
        ..clear()
        ..addAll((m['specValues'] as Map? ?? const {}).map(
            (k, v) => MapEntry('$k', v as Object)));
      if (m['roomTypeValue'] is String) {
        _specValues['room_type'] = '${m['roomTypeValue']}';
      }
      for (final e in (m['specTexts'] as Map? ?? const {}).entries) {
        _controllerFor('${e.key}').text = '${e.value}';
      }
      _roadWidthUnit = '${m['roadWidthUnit'] ?? _roadWidthUnit}';
      _photos
        ..clear()
        ..addAll((m['photos'] as List? ?? const [])
            .map((e) => _PhotoDraft.local('$e')));
      _publishIdempotencyKey = m['idempotencyKey'] as String?;
      _step = (m['step'] as num?)?.toInt() ?? 0;
      _step = _safeStep;
    });
    _draftRestoring = false;
    _draftReady = true;
    _lastSavedDraft = jsonEncode(_draftJson());
  }

  // ------------------------------------------------------------------- photos

  Future<void> _pickPhotos() async {
    final picked = await pickImages(context, maxWidth: 1600, imageQuality: 85);
    if (picked.isEmpty || !mounted) return;
    var skipped = 0;
    final store = ref.read(listingDraftStoreProvider);
    final copied = <String>[];
    for (final x in picked) {
      if (_photos.length + copied.length >= _maxPhotos) {
        skipped++;
        continue;
      }
      if (imageContentType(x.path) == null) {
        skipped++;
        continue;
      }
      final userKey = _draftUserKey;
      final path = userKey == null || userKey.isEmpty
          ? x.path
          : (await store.copyPhoto(userKey, x.path) ?? x.path);
      copied.add(path);
    }
    if (!mounted) return;
    setState(() {
      for (final path in copied) {
        _photos.add(_PhotoDraft.local(path));
      }
    });
    _scheduleSave();
    if (skipped > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '$skipped photo${skipped == 1 ? ' was' : 's were'} skipped (max $_maxPhotos, JPG/PNG/WEBP only).'),
      ));
    }
  }

  void _movePhoto(int from, int to) {
    if (from == to || from < 0 || from >= _photos.length) return;
    setState(() {
      final photo = _photos.removeAt(from);
      final index = to.clamp(0, _photos.length).toInt();
      _photos.insert(index, photo);
    });
    _scheduleSave();
  }

  List<String> get _customRules => _customRuleList;

  void _addCustomRule() {
    final text = _customRule.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _customRuleList.add(text);
      _customRule.clear();
    });
    _scheduleSave();
  }

  String _failureText(Failure f) => f.fieldErrors.isEmpty
      ? f.displayMessage
      : f.fieldErrors.map((e) => '${e.field}: ${e.message}').join('\n');

  // -------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final listingTypesAsync = ref.watch(listingTypesProvider);
    final listingTypes = listingTypesAsync.valueOrNull ?? const <ListingTypeInfo>[];
    if (listingTypes.isNotEmpty) _syncListingTypeId(listingTypes);
    _reconcileRemovedType(listingTypesAsync);
    final AsyncValue<ListingFormConfig?> configAsync = _listingTypeId == null
        ? const AsyncData<ListingFormConfig?>(null)
        : ref.watch(listingFormConfigProvider(_listingTypeId!));
    _formConfig = configAsync.valueOrNull;
    _applyConfigSafeDefaults(_formConfig);
    _reconcileConfigValues(_formConfig);

    final total = _steps.length;
    final current = _currentStep;
    final atMap = current == _WizardStep.location;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selectionDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 120);
    final stepDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final appBarHeight = 68.0 + (textScale > 1 ? (textScale - 1) * 56 : 0);

    // Neutralize the crimson "selected" accent on chips. The primary action
    // button keeps p.primary, so crimson remains the call to action only.
    final neutralPalette = p.copyWith(
      accent: p.ink,
      primarySoft: p.surfaceAlt,
      primarySoftText: p.ink,
    );
    final base = Theme.of(context);
    final neutral = base.copyWith(
      extensions: [neutralPalette],
      colorScheme: base.colorScheme.copyWith(
        primary: p.primary,
        onPrimary: Colors.white,
        primaryContainer: p.surfaceAlt,
        onPrimaryContainer: p.ink,
        secondary: p.ink,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? p.verified : p.surface),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? p.verified.withValues(alpha: 0.45)
                : p.inputBorder),
        overlayColor: WidgetStateProperty.all(p.verified.withValues(alpha: 0.12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.ink),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: p.primaryDisabled,
          disabledForegroundColor: Colors.white70,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: p.inputBorder),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _saveDraft();
    });

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Theme(
        data: neutral,
        child: Scaffold(
          backgroundColor: p.canvas,
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(appBarHeight),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.4,
              child: SafeArea(
              bottom: false,
              child: Container(
                color: p.canvas,
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                  Semantics(
                    button: true,
                    label: 'Close Add listing',
                    child: IconButton(
                      key: const Key('wizard-close'),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Close',
                      onPressed: _busy ? null : _requestClose,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Add listing',
                      textAlign: TextAlign.center,
                      style: t.titleMedium,
                    ),
                  ),
                  SizedBox(
                    width: 62,
                    child: Text(
                      '${_safeStep + 1} of $total',
                      textAlign: TextAlign.end,
                      style: t.labelSmall?.copyWith(color: p.muted),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(
                    value: (_safeStep + 1) / total,
                    minHeight: 3,
                    backgroundColor: p.line,
                    valueColor: AlwaysStoppedAnimation<Color>(p.ink),
                  ),
                ),
              ]),
            ),
          ),
          ),
        ),
          body: Column(children: [
            // Test-visible hook for the dynamic step sequence, without changing
            // any state contract.
            SizedBox(
              width: 0,
              height: 0,
              key: Key(
                'wizard-steps-${_steps.contains(_WizardStep.guestAccess) ? 'with' : 'without'}-guest-access',
              ),
            ),
            if (atMap)
              Expanded(
                child: PinMapPicker(
                  initial: _lat == null ? null : LatLng(_lat!, _lng!),
                  initialAddress: _address.text,
                  requireAddress: true,
                  confirmLabel: _editing ? 'Use this location' : 'Confirm location',
                  onSkip: _editing ? () => _skipSection(_WizardStep.location) : null,
                  onBack: _back,
                  searchHint: 'Search your school, landmark or street',
                  topLeft: _bookingMode == BookingMode.inquiry
                      ? _PrivacyNote(p: p, t: t)
                      : null,
                  onConfirm: (lat, lng, address) {
                    setState(() {
                      _lat = lat;
                      _lng = lng;
                      if (address != null && address.isNotEmpty) {
                        _address.text = address;
                        if (!_areaEdited) _area.text = publicArea(address);
                      }
                      if (_editing) {
                        _step = _steps.indexOf(_WizardStep.review);
                      } else {
                        _step = _steps.indexOf(_WizardStep.basics);
                      }
                    });
                    _saveDraft();
                    _scrollTop();
                  },
                ),
              )
            else ...[
              Expanded(
                child: AnimatedSwitcher(
                  duration: stepDuration,
                  switchInCurve: Curves.easeOut,
                  transitionBuilder: (child, animation) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.03, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey<int>(_safeStep),
                    child: SingleChildScrollView(
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'STEP ${_safeStep + 1} OF $total',
                            key: const Key('wizard-eyebrow'),
                            style: t.labelSmall?.copyWith(
                              color: p.muted,
                              letterSpacing: 0.96,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _stepTitle,
                            key: const Key('wizard-step-title'),
                            style: t.headlineLarge,
                          ),
                          if (_stepHint.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              _stepHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyLarge?.copyWith(color: p.muted),
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (_failure != null) ...[
                            ErrorBanner(_photosFailed
                                ? _editing
                                    ? 'Your changes were saved, but the photos could not be updated. ${_failure!.displayMessage}'
                                    : 'Your listing was submitted, but the photos could not be uploaded. ${_failure!.displayMessage}'
                                : _failureText(_failure!)),
                            const SizedBox(height: 12),
                            if (_photosFailed)
                              Row(children: [
                                Expanded(
                                  child: AppButton(
                                    label: 'Retry upload',
                                    onPressed: _busy ? null : _publish,
                                  ),
                                ),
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
                          _stepContent(
                            p,
                            t,
                            listingTypesAsync,
                            listingTypes,
                            configAsync,
                            selectionDuration,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(top: BorderSide(color: p.line)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_canContinue && _blockingHint != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _blockingHint!,
                              style: t.bodySmall?.copyWith(color: p.muted),
                            ),
                          ),
                        if (_editing)
                          Row(children: [
                            Expanded(
                              child: AppButton(
                                label: current == _WizardStep.review
                                    ? 'Cancel'
                                    : 'Skip',
                                variant: AppButtonVariant.secondary,
                                onPressed: _busy
                                    ? null
                                    : current == _WizardStep.review
                                        ? _close
                                        : () => _skipSection(current),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: AppButton(
                                key: const Key('wizard-continue'),
                                label: _busy
                                    ? _busyLabel
                                    : switch (current) {
                                        _WizardStep.review => 'Save changes',
                                        _ => _fromReview ? 'Done' : 'Continue',
                                      },
                                loading: _busy,
                                onPressed: _canContinue ? _next : null,
                              ),
                            ),
                          ])
                        else
                          Row(children: [
                            if (_safeStep > 0)
                              TextButton(
                                key: const Key('wizard-back'),
                                onPressed: _busy ? null : _back,
                                child: const Text('Back'),
                              ),
                            const Spacer(),
                            SizedBox(
                              width: 220,
                              child: AppButton(
                                key: const Key('wizard-continue'),
                                label: _busy
                                    ? _busyLabel
                                    : switch (current) {
                                        _WizardStep.review => 'Submit',
                                        _ => 'Continue',
                                      },
                                loading: _busy,
                                onPressed: _canContinue ? _next : null,
                              ),
                            ),
                          ]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _stepContent(
    AppPalette p,
    TextTheme t,
    AsyncValue<List<ListingTypeInfo>> typesAsync,
    List<ListingTypeInfo> listingTypes,
    AsyncValue<ListingFormConfig?> configAsync,
    Duration anim,
  ) {
    return switch (_currentStep) {
      _WizardStep.type => _typeStep(p, t, typesAsync, listingTypes, anim),
      _WizardStep.guestAccess => _guestAccessStep(p, t, anim),
      _WizardStep.basics => _basicsStep(p, t, configAsync),
      _WizardStep.amenities => _amenitiesStep(p, t, anim),
      _WizardStep.photos => _photosStep(p, t),
      _WizardStep.title => _titleStep(p, t),
      _WizardStep.price => _priceStep(p, t, anim),
      _WizardStep.review => _reviewStep(p, t),
      _WizardStep.location => const SizedBox.shrink(),
    };
  }

  // -------------------------------------------------------------- step: type

  double _typeTileHeightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    return 62 + (scale - 1) * 42;
  }

  Widget _typeStep(
    AppPalette p,
    TextTheme t,
    AsyncValue<List<ListingTypeInfo>> typesAsync,
    List<ListingTypeInfo> listingTypes,
    Duration anim,
  ) {
    final purposes = _allowedPurposes;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_removedTypeNotice) ...[
        const ErrorBanner(
          'Your saved listing type was removed by the admin. Choose a type again.',
        ),
        const SizedBox(height: 12),
      ],
      typesAsync.when(
        loading: () => GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: _typeTileHeightFor(context),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (var i = 0; i < 6; i++) const _SkeletonTile()],
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: ErrorView(
            failure: err is Failure
                ? err
                : const Failure(
                    type: FailureType.server,
                    message: 'Could not load listing types.',
                  ),
            onRetry: () => ref.invalidate(listingTypesProvider),
          ),
        ),
        data: (_) {
          final choices = _typeChoices(listingTypes);
          if (choices.isEmpty) {
            return Column(children: [
              const EmptyView(
                icon: Icons.category_outlined,
                title: 'No listing types yet',
                message: 'Pull to refresh when your admin has added them.',
              ),
              TextButton.icon(
                key: const Key('wizard-types-retry'),
                onPressed: () => ref.invalidate(listingTypesProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ]);
          }
          return GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: _typeTileHeightFor(context),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final choice in choices)
                _TypeTile(
                  key: ValueKey('wizard-type-${choice.key}'),
                  icon: choice.icon,
                  label: choice.label,
                  selected: choice.types.any((t) => t.id == _listingTypeId),
                  duration: anim,
                  onTap: () => _applySelectedType(choice),
                ),
            ],
          );
        },
      ),
      if (_listingTypeId != null && purposes.isNotEmpty) ...[
        const SizedBox(height: 28),
        Text('Purpose', style: t.titleMedium),
        const SizedBox(height: 12),
        if (purposes.length == 1)
          _ReadOnlyPurpose(label: purposes.first.label, p: p, t: t)
        else
          _Segmented<ListingPurpose>(
            values: purposes,
            labels: {for (final v in purposes) v: v.label},
            value: _purpose,
            onChanged: _applyPurpose,
          ),
      ],
    ]);
  }

  // ------------------------------------------------------ step: guest access

  /// Guest-access options come from the backend `room_type` spec options.
  List<(String, String, String, String, IconData)> _roomOptions() {
    final options = _formConfig?.specifications
            .where((s) => s.code == 'room_type')
            .firstOrNull
            ?.options ??
        const <String>[];
    return [for (final o in options) _roomOption(o)];
  }

  /// Humanize and describe any backend-provided room option without keying off
  /// a hardcoded option list. Known enum codes keep their stable test keys.
  (String, String, String, String, IconData) _roomOption(String raw) {
    final upper = raw.trim().toUpperCase();
    final (key, label, subtitle, icon) = switch (upper) {
      'ENTIRE_PLACE' => ('entirePlace', 'Entire place', 'The whole place to yourself', Icons.home_outlined),
      'PRIVATE_ROOM' => ('privateRoom', 'Private room', 'Your own room, shared spaces', Icons.bed_outlined),
      'SHARED_ROOM' => ('sharedRoom', 'A shared room', 'Share the room with others', Icons.groups_outlined),
      _ => (
          raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ''),
          _humanizeCode(raw),
          'Option provided by the listing type configuration',
          Icons.meeting_room_outlined,
        ),
    };
    return (key, raw, label, subtitle, icon);
  }

  static String _humanizeCode(String raw) {
    final text = raw.trim().replaceAll('_', ' ').toLowerCase();
    return text.isEmpty ? raw : '${text[0].toUpperCase()}${text.substring(1)}';
  }

  String _roomValueForSpace(RoomType space) => switch (space) {
        RoomType.entirePlace => 'ENTIRE_PLACE',
        RoomType.privateRoom => 'PRIVATE_ROOM',
        RoomType.sharedRoom => 'SHARED_ROOM',
      };
  RoomType? _spaceForRoomValue(String value) => switch (value.toUpperCase()) {
        'ENTIRE_PLACE' => RoomType.entirePlace,
        'PRIVATE_ROOM' => RoomType.privateRoom,
        'SHARED_ROOM' => RoomType.sharedRoom,
        _ => null,
      };

  Widget _guestAccessStep(AppPalette p, TextTheme t, Duration anim) {
    final options = _roomOptions()
        .where((option) => !(_type == PropertyType.room &&
            option.$1 == 'entirePlace'))
        .toList();
    final selectedValue = _specValues['room_type']?.toString();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final option in options) ...[
        _OptionCard(
          key: Key('wizard-room-option-${option.$1}'),
          icon: option.$5,
          title: option.$3,
          subtitle: option.$4,
          selected: (selectedValue != null && selectedValue == option.$2) ||
              (selectedValue == null && _guestAccessChosen && _space == _spaceForRoomValue(option.$2)),
          duration: anim,
          onTap: () => setState(() {
            final parsed = _spaceForRoomValue(option.$2);
            if (parsed != null) _space = parsed;
            _specValues['room_type'] = option.$2;
            _guestAccessChosen = true;
            if (!_editing) _applyDefaults();
            _scheduleSave();
          }),
        ),
        const SizedBox(height: 12),
      ],
    ]);
  }

  // ----------------------------------------------------------- step: basics

  Widget _basicsStep(AppPalette p, TextTheme t, AsyncValue<ListingFormConfig?> configAsync) {
    return Form(
      key: _basicsKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _LocationSummary(p: p, t: t, address: _address.text, area: _area.text),
        if ((_failure?.errorFor('address') ?? '').isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            _failure!.errorFor('address')!,
            style: t.bodySmall?.copyWith(color: p.error),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          'Guests only see the area until their booking is paid. The exact address stays private.',
          style: t.bodySmall?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _setStep(_steps.indexOf(_WizardStep.location)),
            icon: const Icon(Icons.map_outlined, size: 18),
            label: Text(
              _address.text.trim().isEmpty ? 'Pick on map' : 'Change on map',
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_listingTypeId == null)
          const EmptyView(
            icon: Icons.tune_rounded,
            title: 'No listing type selected',
            message: 'Choose a listing type to see its questions.',
          )
        else
          configAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => ErrorView(
              failure: err is Failure
                  ? err
                  : const Failure(
                      type: FailureType.server,
                      message: 'Could not load this type\'s questions.',
                    ),
              onRetry: () =>
                  ref.invalidate(listingFormConfigProvider(_listingTypeId!)),
            ),
            data: (cfg) {
              final widgets = _dynamicSpecFields(p, t, cfg);
              if (widgets.isEmpty) {
                return Column(children: [
                  const EmptyView(
                    icon: Icons.tune_rounded,
                    title: 'No fields configured',
                    message: 'Your admin has not added questions for this type yet.',
                  ),
                  TextButton.icon(
                    key: const Key('wizard-config-retry'),
                    onPressed: () =>
                        ref.invalidate(listingFormConfigProvider(_listingTypeId!)),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ]);
              }
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widgets);
            },
          ),
      ]),
    );
  }

  /// Renders only the specifications configured on the backend for this type.
  List<Widget> _dynamicSpecFields(
      AppPalette p, TextTheme t, ListingFormConfig? config) {
    final specs = (config?.specifications ?? const <FormSpecification>[])
        .where((s) => s.code != 'room_type') // handled by guest-access step
        .toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    final widgets = <Widget>[];
    for (final s in specs) {
      if (s.code == 'negotiable') continue;
      if (s.code == 'land_unit') continue; // rendered beside land_area
      if (widgets.isNotEmpty) widgets.add(const SizedBox(height: 14));
      final required = s.required;
      final inputLabel = required ? '${s.name} *' : s.name;
      String? errorText;
      final selected = _specValues[s.code]?.toString();
      final textValue = _specControllers[s.code]?.text.trim() ?? '';
      if (required) {
        if (s.inputType == SpecInputType.select) {
          if ((selected ?? '').trim().isEmpty) errorText = '${s.name} is required.';
        } else if (s.inputType == SpecInputType.number) {
          if (textValue.isEmpty) {
            errorText = '${s.name} is required.';
          } else if (num.tryParse(textValue) == null) {
            errorText = 'Enter a valid number.';
          }
        } else if (textValue.isEmpty && (selected ?? '').trim().isEmpty) {
          errorText = '${s.name} is required.';
        }
      }

      if (const {'bedrooms', 'beds', 'bathrooms', 'max_guests', 'floor'}.contains(s.code) &&
          s.inputType == SpecInputType.number) {
        final value = switch (s.code) {
          'bedrooms' => _bedrooms,
          'beds' => _beds,
          'bathrooms' => _bathrooms,
          'max_guests' => _guests,
          'floor' => int.tryParse(_controllerFor('floor').text) ?? 0,
          _ => 0,
        };
        widgets.add(_StepperRow(
          key: Key('wizard-${s.code == 'max_guests' ? 'guests' : s.code}-stepper'),
          label: s.name,
          value: value,
          min: 0,
          max: s.code == 'max_guests' ? 30 : 50,
          required: required,
          errorText: required && value <= 0 ? '${s.name} is required.' : null,
          onChanged: (v) {
            setState(() {
              switch (s.code) {
                case 'bedrooms':
                  _bedrooms = v;
                case 'beds':
                  _beds = v;
                case 'bathrooms':
                  _bathrooms = v;
                case 'max_guests':
                  _guests = v;
                case 'floor':
                  _controllerFor('floor').text = '$v';
                  _specValues['floor'] = '$v';
              }
            });
            _scheduleSave();
          },
        ));
        continue;
      }

      if (s.code == 'land_area') {
        final unitSpec = specs.where((x) => x.code == 'land_unit').firstOrNull;
        final unitOptions = unitSpec?.options ?? const <String>[];
        final currentUnit = _specValues['land_unit']?.toString();
        final unitValue = (currentUnit != null && unitOptions.contains(currentUnit))
            ? currentUnit
            : (unitOptions.isNotEmpty ? unitOptions.first : null);
        widgets.add(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: _SpecTextField(
                key: Key('wizard-spec-${s.code}'),
                label: s.name,
                controller: _controllerFor(s.code),
                required: required,
                errorText: required && _controllerFor(s.code).text.trim().isEmpty
                    ? '${s.name} is required.'
                    : null,
                onChanged: (_) => setState(() {}),
                keyboardType: s.inputType == SpecInputType.number
                    ? TextInputType.number
                    : TextInputType.text,
              ),
            ),
            if (unitOptions.isNotEmpty) ...[
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  key: const Key('wizard-spec-land_unit'),
                  value: unitValue,
                  decoration: const InputDecoration(labelText: 'Unit'),
                  items: [for (final u in unitOptions) DropdownMenuItem(value: u, child: Text(u))],
                  onChanged: (v) => setState(() => _setSpec('land_unit', v ?? unitValue!)),
                ),
              ),
            ],
          ],
        ));
        continue;
      }

      if (s.code == 'road_width_ft') {
        widgets.add(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: _SpecTextField(
                key: Key('wizard-spec-${s.code}'),
                label: s.name,
                controller: _controllerFor(s.code),
                required: required,
                errorText: errorText,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                key: const Key('wizard-spec-road_width_unit'),
                value: _roadWidthUnit,
                decoration: const InputDecoration(labelText: 'Unit'),
                items: const [
                  DropdownMenuItem(value: 'ft', child: Text('ft')),
                  DropdownMenuItem(value: 'm', child: Text('m')),
                ],
                onChanged: (v) => setState(() => _roadWidthUnit = v ?? 'ft'),
              ),
            ),
          ],
        ));
        continue;
      }

      if (s.code == 'facing' && s.options.isNotEmpty) {
        final options = s.options;
        final current = _specValues[s.code]?.toString();
        widgets.add(DropdownButtonFormField<String>(
          key: Key('wizard-spec-${s.code}'),
          value: (current != null && options.contains(current)) ? current : null,
          decoration: InputDecoration(
              labelText: inputLabel, errorText: errorText),
          items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o))],
          onChanged: (v) => setState(() => _setSpec(s.code, v ?? '')),
        ));
        continue;
      }

      if (s.inputType == SpecInputType.select && s.options.isNotEmpty) {
        if (s.options.length > 3) {
          widgets.add(DropdownButtonFormField<String>(
            key: Key('wizard-spec-${s.code}'),
            value: (selected != null && s.options.contains(selected)) ? selected : null,
            decoration: InputDecoration(
                labelText: inputLabel, errorText: errorText),
            items: [
              for (final o in s.options)
                DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => _setSpec(s.code, v ?? ''),
          ));
        } else {
          widgets.add(_SpecChoiceRow(
            key: Key('wizard-spec-${s.code}'),
            label: s.name,
            required: required,
            errorText: errorText,
            options: s.options,
            value: selected,
            onChanged: (v) => _setSpec(s.code, v),
          ));
        }
      } else {
        widgets.add(_SpecTextField(
          key: Key('wizard-spec-${s.code}'),
          label: s.name,
          unit: s.unit,
          controller: _controllerFor(s.code),
          required: required,
          errorText: errorText,
          onChanged: (_) => setState(() {}),
          keyboardType: s.inputType == SpecInputType.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
        ));
      }
    }
    return widgets;
  }

  // ------------------------------------------------------- step: amenities

  Widget _amenitiesStep(AppPalette p, TextTheme t, Duration anim) {
    final allowedIds = _formConfig?.amenities;
    final amenities = ref.watch(amenitiesProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'You can add more after you publish.',
        style: t.bodyMedium?.copyWith(color: p.muted),
      ),
      const SizedBox(height: 16),
      amenities.when(
        loading: () => GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (var i = 0; i < 6; i++) const _SkeletonTile()],
        ),
        error: (_, __) => ErrorView(
          failure: const Failure(
            type: FailureType.server,
            message: 'Could not load amenities.',
          ),
          onRetry: () => ref.invalidate(amenitiesProvider),
        ),
        data: (all) {
          final list = allowedIds == null || allowedIds.isEmpty
              ? all
              : all.where((a) => allowedIds.contains(a.id)).toList();
          if (list.isEmpty) {
            return Column(children: [
              const EmptyView(
                icon: Icons.sensors_outlined,
                title: 'No amenities available',
                message: 'Skip this step and add them after publishing.',
              ),
              TextButton.icon(
                key: const Key('wizard-amenities-retry'),
                onPressed: () => ref.invalidate(amenitiesProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ]);
          }
          return GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final a in list)
                _AmenityTile(
                  key: Key('wizard-amenity-${a.id}'),
                  amenity: a,
                  selected: _amenities.contains(a.id),
                  duration: anim,
                  onTap: () => setState(() {
                    _amenities.contains(a.id)
                        ? _amenities.remove(a.id)
                        : _amenities.add(a.id);
                  }),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 28),
      Text('House rules', style: t.titleMedium),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final r in ListingTemplates.suggestedRules)
          FilterPill(
            label: r,
            selected: _rules.contains(r),
            onTap: () => setState(
              () => _rules.contains(r) ? _rules.remove(r) : _rules.add(r),
            ),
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

  // ------------------------------------------------------------ step: photos

  Widget _photosStep(AppPalette p, TextTheme t) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _DashedBox(
        onTap: _pickPhotos,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.add_photo_alternate_outlined, size: 34, color: p.ink),
          const SizedBox(height: 8),
          Text('Add photos', style: t.titleSmall?.copyWith(color: p.ink)),
          const SizedBox(height: 4),
          Text(
            'JPG, PNG or WEBP \u00b7 up to $_maxPhotos',
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      Row(children: [
        Text(
          '${_photos.length} photo${_photos.length == 1 ? '' : 's'} added',
          key: const Key('wizard-photo-counter'),
          style: t.titleSmall,
        ),
        const Spacer(),
        if (_photos.isNotEmpty)
          Text(
            'Drag to reorder \u00b7 first is cover',
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
      ]),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [for (var i = 0; i < _photos.length; i++) _photoTile(p, t, i)],
      ),
    ]);
  }

  Widget _photoImage(_PhotoDraft photo, AppPalette p) {
    final path = photo.localPath;
    if (path != null) {
      final file = File(path);
      if (!file.existsSync()) {
        return Container(
          color: p.surfaceAlt,
          alignment: Alignment.center,
          child: Icon(Icons.broken_image_outlined, color: p.muted),
        );
      }
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          color: p.surfaceAlt,
          alignment: Alignment.center,
          child: Icon(Icons.broken_image_outlined, color: p.muted),
        ),
      );
    }
    return CachedNetworkImage(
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

  Widget _photoTile(AppPalette p, TextTheme t, int i) {
    final photo = _photos[i];
    final tile = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.button),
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
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text('Cover',
                  style: t.labelMedium?.copyWith(fontSize: 11, color: p.canvas)),
            ),
          ),
        Positioned(
          right: 4,
          top: 4,
          child: Semantics(
            button: true,
            label: 'Remove photo ${i + 1}',
            child: GestureDetector(
              onTap: () => setState(() => _photos.removeAt(i)),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: p.canvas.withValues(alpha: 0.85),
                child: Icon(Icons.close_rounded, size: 18, color: p.ink),
              ),
            ),
          ),
        ),
        if (i != 0)
          Positioned(
            left: 4,
            top: 4,
            child: Semantics(
              button: true,
              label: 'Make photo ${i + 1} the cover',
              child: GestureDetector(
                onTap: () => setState(() {
                  final cover = _photos.removeAt(i);
                  _photos.insert(0, cover);
                }),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: p.canvas.withValues(alpha: 0.85),
                  child: Icon(Icons.star_outline_rounded, size: 18, color: p.ink),
                ),
              ),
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
                  borderRadius: BorderRadius.circular(AppRadii.button),
                  child: _photoImage(photo, p),
                ),
              ),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: tile),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.button),
              border: highlighted
                  ? Border.all(color: p.ink, width: 2)
                  : Border.all(color: Colors.transparent, width: 2),
            ),
            child: tile,
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------ step: title

  Widget _titleStep(AppPalette p, TextTheme t) {
    return Form(
      key: _textKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.auto_fix_high_rounded, size: 18, color: p.muted),
          const SizedBox(width: 8),
          Text(
            'Generated from your answers',
            key: const Key('wizard-generated-label'),
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
        ]),
        const SizedBox(height: 16),
        if (_titleEdited || _descriptionEdited)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('wizard-regenerate-text'),
              onPressed: _busy ? null : _regenerateText,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Regenerate'),
            ),
          ),
        AppTextField(
          key: const Key('wizard-title-field'),
          label: 'Title',
          controller: _title,
          maxLines: 2,
          onChanged: (v) {
            _titleEdited = true;
            _scheduleSave();
            setState(() {});
          },
          validator: (v) {
            final s = v?.trim() ?? '';
            if (s.isEmpty) return 'Give your place a title';
            if (s.length > 50) return 'Use at most 50 characters';
            return null;
          },
          errorText: _failure?.errorFor('title'),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${_title.text.length}/50',
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
        ),
        const SizedBox(height: 12),
        AppTextField(
          key: const Key('wizard-description-field'),
          label: 'Description',
          controller: _description,
          maxLines: 8,
          onChanged: (v) {
            _descriptionEdited = true;
            _scheduleSave();
            setState(() {});
          },
          validator: (v) => Validators.required(v, 'Describe your place'),
          errorText: _failure?.errorFor('description'),
        ),
      ]),
    );
  }

  // ----------------------------------------------------------- step: price

  Widget _priceStep(AppPalette p, TextTheme t, Duration anim) {
    final suggestions = ListingTemplates.of(_type, _space).rentSuggestions;
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final hasProfileContact = profile != null &&
        (profile.fullName ?? '').trim().isNotEmpty &&
        (profile.phoneNumber ?? '').trim().isNotEmpty;
    final showContactFields = _isThirdParty || (!hasProfileContact && !_editing);
    final contactRequired = _isThirdParty || (!hasProfileContact && !_editing);
    final modes = _allowedBookingModes;
    if (_isLandLike && _bookingMode != BookingMode.inquiry) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isLandLike && _bookingMode != BookingMode.inquiry) {
          setState(() => _bookingMode = BookingMode.inquiry);
        }
      });
    } else if (!modes.contains(_bookingMode) && modes.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !modes.contains(_bookingMode)) {
          setState(() => _bookingMode = modes.first);
        }
      });
    }

    return Form(
      key: _priceKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppTextField(
          label: _purpose == ListingPurpose.forSale ? 'Price (Rs)' : 'Rent (Rs)',
          controller: _rent,
          keyboardType: TextInputType.number,
          hint: formatNumber(suggestions[1]),
          onChanged: (_) => setState(() {}),
          validator: (v) {
            final n = num.tryParse((v ?? '').trim());
            if (n == null || n <= 0) {
              return _purpose == ListingPurpose.forSale
                  ? 'Enter the price'
                  : 'Enter the rent';
            }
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
        Text(_isLandLike ? 'Price per' : 'Charged', style: t.labelMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final pt in (_isLandLike
              ? const [
                  PricingType.perAana,
                  PricingType.perRopani,
                  PricingType.perKattha,
                  PricingType.perSqft,
                  PricingType.total,
                ]
              : const [PricingType.perMonth, PricingType.perNight]))
            FilterPill(
              label: switch (pt) {
                PricingType.perAana => 'per Aana',
                PricingType.perRopani => 'per Ropani',
                PricingType.perKattha => 'per Kattha',
                PricingType.perSqft => 'per sq ft',
                PricingType.total => 'total',
                _ => pt.unit.replaceFirst('/ ', 'per '),
              },
              selected: _pricing == pt,
              onTap: () => setState(() => _pricing = pt),
            ),
        ]),
        if (!_isLandLike) ...[
          const SizedBox(height: 24),
          Text('Booking type', style: t.labelMedium),
          const SizedBox(height: 8),
          for (final mode in modes) ...[
            _OptionCard(
              key: Key('wizard-booking-mode-${mode.name}'),
              icon: switch (mode) {
                BookingMode.direct => Icons.flash_on_outlined,
                BookingMode.request => Icons.hourglass_top_outlined,
                BookingMode.inquiry => Icons.mail_outline_rounded,
              },
              title: switch (mode) {
                BookingMode.direct => 'Instant booking',
                BookingMode.request => 'Request to book',
                BookingMode.inquiry => 'Ask / visit request',
              },
              subtitle: switch (mode) {
                BookingMode.direct => 'Guests can book instantly.',
                BookingMode.request => 'You approve before it is confirmed.',
                BookingMode.inquiry =>
                  'Guests send an inquiry. Exact location stays hidden until you accept.',
              },
              selected: _bookingMode == mode,
              duration: anim,
              onTap: () => setState(() {
                _bookingMode = mode;
                _bookingModeTouched = true;
              }),
            ),
            const SizedBox(height: 12),
          ],
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Price negotiable'),
          subtitle: Text(
            _bookingMode == BookingMode.direct
                ? 'Guests can call to negotiate the rent directly.'
                : 'Guests can propose their offer price when requesting.',
            style: t.bodySmall,
          ),
          value: _negotiable,
          onChanged: (v) => setState(() => _negotiable = v),
        ),
        if (_purpose != ListingPurpose.forSale) ...[
          const SizedBox(height: 16),
          Text('Minimum stay', style: t.labelMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in const [0, 1, 3, 6, 12])
              FilterPill(
                label: m == 0 ? 'No minimum stay' : '$m month${m == 1 ? '' : 's'}',
                selected: _minStay == m,
                onTap: () => setState(() => _minStay = m),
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
        ],
        const SizedBox(height: 24),
        Text('Who are you listing for?', style: t.labelMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilterPill(
            label: 'Myself (owner)',
            selected: !_isThirdParty,
            onTap: () => setState(() {
              _isThirdParty = false;
              _thirdPartyTouched = true;
              _customHostContact = false;
              if (!_editing && !_bookingModeTouched) {
                _bookingMode = BookingMode.direct;
              }
            }),
          ),
          FilterPill(
            label: 'Someone else (third-party)',
            selected: _isThirdParty,
            onTap: () => setState(() {
              _isThirdParty = true;
              _thirdPartyTouched = true;
              if (!_editing && !_bookingModeTouched) {
                _bookingMode = BookingMode.request;
              }
            }),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _isThirdParty
                ? 'List on behalf of a property owner and provide their contact details. Details stay hidden until a booking is confirmed.'
                : 'Uses your own contact details. Details stay hidden until a booking is confirmed.',
            style: t.bodySmall,
          ),
        ),
        const SizedBox(height: 14),
        if (!_isThirdParty && hasProfileContact)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Contact shown to guests',
                  style: t.labelMedium?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(profile.fullName ?? '').trim()} \u00b7 ${profile.phoneNumber!.trim()}',
                  style: t.bodyMedium?.copyWith(color: p.ink),
                ),
              ],
            ),
          ),
        if (showContactFields) ...[
          if (!_isThirdParty && !hasProfileContact && !_editing)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Add contact details for confirmed guests (your profile has no phone number yet).',
                style: t.bodySmall?.copyWith(color: p.muted),
              ),
            )
          else if (!_isThirdParty && hasProfileContact)
            const SizedBox(height: 12),
          AppTextField(
            label: _isThirdParty ? 'Owner / contact name' : 'Contact name',
            controller: _contactName,
            hint: _isThirdParty ? 'e.g. Ramesh Karki' : profile?.fullName,
            validator: (v) {
              final s = v?.trim() ?? '';
              if (contactRequired && s.isEmpty) return 'Enter a contact name';
              if (s.length > 120) return 'Use at most 120 characters';
              return null;
            },
            errorText: _failure?.errorFor('contactInfo.name') ??
                _failure?.errorFor('name'),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: _isThirdParty ? 'Owner / contact phone' : 'Contact phone',
            controller: _contactPhone,
            keyboardType: TextInputType.phone,
            hint: '+977-9800000000',
            validator: (v) => Validators.phone(
              v,
              required: contactRequired,
              emptyMessage: 'Enter a contact phone number',
            ),
            errorText: _failure?.errorFor('contactInfo.phoneNumber') ??
                _failure?.errorFor('phoneNumber'),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'WhatsApp number (optional)',
            controller: _contactWhatsapp,
            keyboardType: TextInputType.phone,
            hint: 'Same as phone number if left blank',
            validator: (v) => Validators.phone(
              v,
              required: false,
              invalidMessage: 'Enter a valid WhatsApp number',
            ),
            errorText: _failure?.errorFor('contactInfo.whatsappNumber') ??
                _failure?.errorFor('whatsappNumber'),
          ),
        ],
      ]),
    );
  }

  // ----------------------------------------------------------- step: review

  Widget _reviewStep(AppPalette p, TextTheme t) {
    final amenityNames = ref
            .watch(amenitiesProvider)
            .valueOrNull
            ?.where((a) => _amenities.contains(a.id))
            .map((a) => a.name)
            .toList() ??
        const <String>[];
    final rules = [..._rules, ..._customRules];
    final action = _editing ? 'Change' : 'Edit';
    final typeLabel = _listingTypeId == null
        ? _type.label
        : (_typeById(_listingTypeId)?.name ?? _type.label);
    final accessLabel = _showGuestAccess ? ' \u00b7 ${_space.label}' : '';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _ReviewCard(
        title: 'Place',
        actionKey: const Key('wizard-edit-place'),
        actionLabel: action,
        onEdit: () => _openSection(_WizardStep.type),
        lines: [
          '$typeLabel$accessLabel',
          _purpose.label,
        ],
      ),
      _ReviewCard(
        title: 'Location and details',
        actionKey: const Key('wizard-edit-details'),
        actionLabel: action,
        onEdit: () => _openSection(_WizardStep.basics),
        lines: [
          _address.text.trim(),
          if (_area.text.trim().isNotEmpty) _area.text.trim(),
          ...() {
            if (!_supportsRooms) return const <String>[];
            final cfgNull = _formConfig == null;
            final parts = <String>[];
            if (_configHas('bedrooms') || cfgNull) {
              parts.add('$_bedrooms bedroom${_bedrooms == 1 ? '' : 's'}');
            }
            if (_configHas('beds') || cfgNull) {
              parts.add('$_beds bed${_beds == 1 ? '' : 's'}');
            }
            if (_configHas('bathrooms') || cfgNull) {
              parts.add('$_bathrooms bath');
            }
            if (_configHas('max_guests') || cfgNull) {
              parts.add('up to $_guests guest${_guests == 1 ? '' : 's'}');
            }
            return parts.isEmpty ? const <String>[] : <String>[parts.join(', ')];
          }(),
          if (_isLandLike && _specText('land_area').isNotEmpty)
            'Land area ${_specText('land_area')} ${_specText('land_unit').isNotEmpty ? _specText('land_unit') : 'Sq. Ft.'}',
        ],
      ),
      _ReviewCard(
        title: 'Title and description',
        actionKey: const Key('wizard-edit-title'),
        actionLabel: action,
        onEdit: () => _openSection(_WizardStep.title),
        lines: [_title.text.trim(), _description.text.trim()],
        maxLines: 3,
      ),
      _ReviewCard(
        title: 'Price, contact & booking',
        actionKey: const Key('wizard-edit-price'),
        actionLabel: action,
        onEdit: () => _openSection(_WizardStep.price),
        lines: [
          '${formatRs(_rentValue)} ${_pricing?.unit ?? ''}'.trim(),
          _depositMonths == 0
              ? 'No deposit'
              : 'Deposit ${formatRs(_rentValue * _depositMonths)}',
          if (_purpose != ListingPurpose.forSale)
            _minStay == 0
                ? 'No minimum stay'
                : 'Minimum stay $_minStay month${_minStay == 1 ? '' : 's'}',
          switch (_bookingMode) {
            BookingMode.direct => 'Instant booking',
            BookingMode.request => 'Request to book',
            BookingMode.inquiry => 'Ask / visit request',
          },
          if (_isThirdParty)
            'Third-party listing${_contactName.text.trim().isNotEmpty ? ' \u00b7 ${_contactName.text.trim()}' : ''}${_contactPhone.text.trim().isNotEmpty ? ' (${_contactPhone.text.trim()})' : ''}'
          else if (_contactPhone.text.trim().isNotEmpty)
            'Contact: ${_contactName.text.trim().isNotEmpty ? '${_contactName.text.trim()} \u00b7 ' : ''}${_contactPhone.text.trim()}'
          else
            'Owner listing (uses your profile contact)',
        ],
      ),
      _ReviewCard(
        title: 'Photos',
        actionKey: const Key('wizard-edit-photos'),
        actionLabel: action,
        onEdit: () => _openSection(_WizardStep.photos),
        lines: [
          _photos.isEmpty
              ? 'No photos yet (you can add them later)'
              : '${_photos.length} photo${_photos.length == 1 ? '' : 's'}, first one is the cover'
        ],
      ),
      if (!_isLandLike)
        _ReviewCard(
          title: 'Amenities and rules',
          actionKey: const Key('wizard-edit-amenities'),
          actionLabel: action,
          onEdit: () => _openSection(_WizardStep.amenities),
          lines: [
            amenityNames.isEmpty ? 'No amenities selected' : amenityNames.join(', '),
            rules.isEmpty ? 'No house rules' : rules.join(' \u00b7 '),
          ],
        ),
      const SizedBox(height: 4),
      Text(
        _editing
            ? 'Tap Change on a section you want to update. Everything else stays as it is, and nothing is saved until you tap Save changes.'
            : 'Your listing will be reviewed by an admin before it goes live. You can manage it from My listings.',
        style: t.bodyMedium,
      ),
    ]);
  }
}

/// A photo already on the listing, or a new local file waiting to upload.
