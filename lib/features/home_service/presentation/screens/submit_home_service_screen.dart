import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/image_pick.dart';
import 'package:hamrospace/core/widgets/filter_pill.dart';
import 'package:hamrospace/core/widgets/pin_map_picker.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';
import 'package:hamrospace/features/home_service/presentation/util/service_templates.dart';
import 'package:latlong2/latlong.dart';

class SubmitHomeServiceScreen extends ConsumerStatefulWidget {
  const SubmitHomeServiceScreen({super.key, this.existing});
  final HomeServiceProvider? existing;

  @override
  ConsumerState<SubmitHomeServiceScreen> createState() =>
      _SubmitHomeServiceScreenState();
}

class _SubmitHomeServiceScreenState
    extends ConsumerState<SubmitHomeServiceScreen> {
  final _formKeys = [
    GlobalKey<FormState>(),
    GlobalKey<FormState>(),
    GlobalKey<FormState>()
  ];
  int _step = 0;
  bool _saving = false;
  HomeServiceProvider? _existing;

  String? _categoryId;
  final _offers = TextEditingController();
  final _charge = TextEditingController();
  final _desc = TextEditingController();
  final _customService = TextEditingController();
  final List<String> _customServices = [];
  bool _descEdited = false;

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  String? _localPhotoPath;

  final _city = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();

  static const _steps = [
    _StepMeta('Service', Icons.handyman_outlined),
    _StepMeta('Profile', Icons.person_outline),
    _StepMeta('Location', Icons.location_on_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _existing = widget.existing ?? ref.read(editingHomeServiceProvider);
    final e = _existing;
    if (e != null) {
      _categoryId = e.categoryId;
      _offers.text = e.servicesOffered ?? '';
      if (e.serviceCharge != null) {
        _charge.text = e.serviceCharge!.toStringAsFixed(0);
      }
      _desc.text = e.description ?? '';
      _name.text = e.name;
      _phone.text = e.phoneNumber;
      _whatsapp.text = e.whatsappNumber ?? '';
      _city.text = e.city ?? '';
      _address.text = e.address ?? '';
      if (e.latitude != null) _lat.text = e.latitude!.toStringAsFixed(6);
      if (e.longitude != null) _lng.text = e.longitude!.toStringAsFixed(6);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _offers,
      _charge,
      _desc,
      _customService,
      _name,
      _phone,
      _whatsapp,
      _city,
      _address,
      _lat,
      _lng
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );

  List<ServiceCategory> _ordered(List<ServiceCategory> cats) {
    const preferred = ['Electrician', 'Mover', 'Plumber', 'Cleaning'];
    final byName = {for (final c in cats) c.name.toLowerCase(): c};
    final result = <ServiceCategory>[];
    for (final name in preferred) {
      final c = byName.remove(name.toLowerCase());
      if (c != null) result.add(c);
    }
    result.addAll(
        byName.values.where((c) => c.name.toLowerCase() != 'carpenter'));
    return result;
  }

  String _categoryName(List<ServiceCategory> categories) {
    final id = _categoryId;
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    return categories.isNotEmpty ? categories.first.name : '';
  }

  List<String> _serviceTokens() => _offers.text
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  bool _hasService(String service) =>
      _serviceTokens().any((t) => t.toLowerCase() == service.toLowerCase());

  void _syncDescriptionFromServices(String categoryName) {
    if (_descEdited && _desc.text.trim().isNotEmpty) return;
    final tokens = _serviceTokens();
    if (tokens.isEmpty) {
      _desc.clear();
    } else {
      final cat = categoryName.trim().isEmpty
          ? 'home'
          : categoryName.trim().toLowerCase();
      _desc.text =
          'I provide $cat services including ${tokens.join(', ')}. Reliable work with transparent pricing\u2014call or message me to book a visit.';
    }
  }

  void _toggleService(String service, String categoryName) {
    final tokens = _serviceTokens();
    final exists = tokens.any((t) => t.toLowerCase() == service.toLowerCase());
    setState(() {
      if (exists) {
        tokens.removeWhere((t) => t.toLowerCase() == service.toLowerCase());
      } else {
        tokens.add(service);
      }
      _offers.text = tokens.join(', ');
      _syncDescriptionFromServices(categoryName);
    });
  }

  void _addCustomService(String categoryName) {
    final text = _customService.text.trim();
    if (text.isEmpty) return;
    setState(() {
      if (!_customServices.any((s) => s.toLowerCase() == text.toLowerCase()) &&
          !_hasService(text)) {
        _customServices.add(text);
        final tokens = _serviceTokens()..add(text);
        _offers.text = tokens.join(', ');
        _syncDescriptionFromServices(categoryName);
      }
      _customService.clear();
    });
  }

  void _removeCustomService(String service, String categoryName) {
    setState(() {
      _customServices
          .removeWhere((s) => s.toLowerCase() == service.toLowerCase());
      final tokens = _serviceTokens()
        ..removeWhere((t) => t.toLowerCase() == service.toLowerCase());
      _offers.text = tokens.join(', ');
      _syncDescriptionFromServices(categoryName);
    });
  }

  Future<void> _pickPhoto() async {
    final picked =
        await pickSingleImage(context, maxWidth: 1200, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() => _localPhotoPath = picked.path);
  }

  Future<void> _pickOnMap() async {
    final initialLat = double.tryParse(_lat.text.trim());
    final initialLng = double.tryParse(_lng.text.trim());
    await Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        body: PinMapPicker(
          initial: (initialLat != null && initialLng != null)
              ? LatLng(initialLat, initialLng)
              : null,
          confirmLabel: 'Use this location',
          onSkip: () => Navigator.pop(context),
          onConfirm: (lat, lng, address) {
            setState(() {
              _lat.text = lat.toStringAsFixed(6);
              _lng.text = lng.toStringAsFixed(6);
              if ((address ?? '').trim().isNotEmpty &&
                  _address.text.trim().isEmpty) {
                _address.text = address!.trim();
              }
            });
            Navigator.pop(context);
          },
        ),
      ),
    ));
  }

  void _next(List<ServiceCategory> categories) {
    final valid = _formKeys[_step].currentState?.validate() ?? false;
    if (!valid) return;
    if (_step == 0) {
      final categoryId =
          _categoryId ?? (categories.isNotEmpty ? categories.first.id : null);
      if (categoryId == null) {
        _snack('Please select a service type');
        return;
      }
      _categoryId = categoryId;
    }
    if (_step < 2) setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  /// Restore one step to the values the service had when editing started.
  void _restoreSection(int step) {
    final e = _existing;
    if (e == null) return;
    switch (step) {
      case 0:
        _categoryId = e.categoryId;
        _offers.text = e.servicesOffered ?? '';
        _charge.text =
            e.serviceCharge == null ? '' : e.serviceCharge!.toStringAsFixed(0);
        _desc.text = e.description ?? '';
        _descEdited = false;
        _customServices.clear();
        _customService.clear();
        break;
      case 1:
        _localPhotoPath = null;
        _name.text = e.name;
        _phone.text = e.phoneNumber;
        _whatsapp.text = e.whatsappNumber ?? '';
        _desc.text = e.description ?? '';
        _descEdited = false;
        break;
      case 2:
        _city.text = e.city ?? '';
        _address.text = e.address ?? '';
        _lat.text = e.latitude == null ? '' : e.latitude!.toStringAsFixed(6);
        _lng.text = e.longitude == null ? '' : e.longitude!.toStringAsFixed(6);
        break;
    }
  }

  /// Skip this edit step: keep the original values and move on.
  void _skipSection(int step, List<ServiceCategory> categories) {
    if (_existing == null) return;
    setState(() => _restoreSection(step));
    if (step < 2) {
      setState(() => _step = step + 1);
    } else {
      _submit(categories);
    }
  }

  Future<void> _submit(List<ServiceCategory> categories) async {
    final valid = _formKeys[_step].currentState?.validate() ?? false;
    if (!valid) return;
    final categoryId =
        _categoryId ?? (categories.isNotEmpty ? categories.first.id : null);
    if (categoryId == null) {
      _snack('Please select a service type');
      return;
    }
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat == null || lng == null) {
      _snack('Please pick your location on the map');
      return;
    }
    setState(() => _saving = true);
    final isEdit = _existing != null;
    final body = {
      'categoryId': categoryId,
      'name': _name.text.trim(),
      'photoUrl': isEdit ? _existing!.photoUrl : null,
      'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      'servicesOffered':
          _offers.text.trim().isEmpty ? null : _offers.text.trim(),
      'serviceCharge': _charge.text.trim().isEmpty
          ? null
          : double.tryParse(_charge.text.trim()),
      'phoneNumber': _phone.text.trim(),
      'whatsappNumber':
          _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
      'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
      'city': _city.text.trim().isEmpty ? null : _city.text.trim(),
      'latitude':
          _lat.text.trim().isEmpty ? null : double.tryParse(_lat.text.trim()),
      'longitude':
          _lng.text.trim().isEmpty ? null : double.tryParse(_lng.text.trim()),
      'active': isEdit ? _existing!.active : true,
    };

    final res = isEdit
        ? await ref
            .read(homeServiceRepositoryProvider)
            .updateMyHomeService(_existing!.id, body)
        : await ref.read(homeServiceRepositoryProvider).submitHomeService(body);
    if (!mounted) return;
    HomeServiceProvider? saved = res.fold((f) {
      _snack(f.displayMessage);
      return null;
    }, (d) => d);
    if (saved == null) {
      setState(() => _saving = false);
      return;
    }
    if (_localPhotoPath != null && _localPhotoPath!.isNotEmpty) {
      final upload = await ref.read(homeServiceRepositoryProvider).uploadImage(saved.id, _localPhotoPath!);
      if (!mounted) return;
      final uploaded = upload.fold((f) {
        _snack(f.displayMessage);
        return null;
      }, (d) => d);
      if (uploaded != null) saved = uploaded;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _existing = saved;
      _localPhotoPath = null;
    });
    ref.invalidate(myHomeServicesProvider);
    ref.invalidate(homeServicesProvider);
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: context.palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: context.palette.line),
          ),
          icon: Icon(Icons.check_circle_outline,
              size: 40, color: context.palette.verified),
          title: Text(isEdit ? 'Service updated' : 'Submitted for approval',
              style: TextStyle(
                  color: context.palette.ink, fontWeight: FontWeight.w700)),
          content: Text(
            isEdit
                ? 'Your changes have been saved.'
                : 'Your service profile was submitted. An admin will review it before it appears publicly.',
            style: TextStyle(color: context.palette.muted),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(
                foregroundColor: context.palette.ink,
                minimumSize: const Size(44, 44),
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(serviceCategoriesProvider);
    return Scaffold(
      backgroundColor: context.palette.canvas,
      appBar: AppBar(
        backgroundColor: context.palette.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Go back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(Icons.arrow_back_rounded, color: context.palette.ink),
        ),
        title: Text('Offer a service',
            style: TextStyle(
                color: context.palette.ink, fontWeight: FontWeight.w700)),
      ),
      body: catsAsync.when(
        loading: () => Center(
            child: CircularProgressIndicator(color: context.palette.ink)),
        error: (e, _) => ErrorView(
          failure: e is Failure
              ? e
              : Failure(type: FailureType.unknown, message: e.toString()),
          onRetry: () => ref.invalidate(serviceCategoriesProvider),
        ),
        data: (rawCats) {
          final categories = _ordered(rawCats);
          _categoryId ??= categories.isNotEmpty ? categories.first.id : null;
          return Column(
            children: [
              _StepHeader(step: _step, steps: _steps),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _buildStep(context, categories),
                  ),
                ),
              ),
              _BottomBar(
                step: _step,
                saving: _saving,
                editing: _existing != null,
                onBack: _step == 0 ? null : _back,
                onSkip: _existing != null
                    ? () => _skipSection(_step, categories)
                    : null,
                onNext: () =>
                    _step == 2 ? _submit(categories) : _next(categories),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStep(BuildContext context, List<ServiceCategory> categories) {
    final t = Theme.of(context).textTheme;

    InputDecoration dec(String label,
            {String? hint, IconData? icon, String? helper}) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: helper,
          labelStyle: TextStyle(color: context.palette.muted),
          hintStyle: TextStyle(color: context.palette.muted),
          helperStyle: TextStyle(color: context.palette.muted),
          prefixIcon:
              icon == null ? null : Icon(icon, color: context.palette.muted),
          filled: true,
          fillColor: context.palette.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: context.palette.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: context.palette.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: context.palette.muted),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: context.palette.error),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: context.palette.error),
          ),
        );

    Widget intro(String title, String subtitle) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800, color: context.palette.ink)),
            const SizedBox(height: 6),
            Text(subtitle,
                style: t.bodyMedium?.copyWith(color: context.palette.muted)),
          ]),
        );

    if (_step == 0) {
      final categoryName = _categoryName(categories);
      final selectedCategoryId =
          _categoryId ?? (categories.isNotEmpty ? categories.first.id : null);
      final template = ServiceTemplates.of(categoryName);
      final remoteTemplates = ref
          .watch(serviceOfferingTemplatesProvider(selectedCategoryId))
          .valueOrNull;
      final predefinedChips =
          (remoteTemplates != null && remoteTemplates.isNotEmpty)
              ? remoteTemplates.map((e) => e.name).toList()
              : template.serviceChips;
      final customChips = _customServices
          .where((s) =>
              !predefinedChips.any((t) => t.toLowerCase() == s.toLowerCase()))
          .toList();

      return Form(
        key: _formKeys[0],
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            intro(
                'What service do you provide?',
                categoryName.isEmpty
                    ? 'Tell people what kind of work you do and your starting price.'
                    : 'Choose what you offer for $categoryName and set your starting price.'),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              dropdownColor: context.palette.surface,
              style: TextStyle(color: context.palette.ink, fontSize: 16),
              decoration: dec('Service type *', icon: Icons.category_outlined),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c.id, child: Text(c.name))
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _categoryId = v;
                  _offers.clear();
                  _desc.clear();
                  _descEdited = false;
                  _customServices.clear();
                  _customService.clear();
                });
              },
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Select a service type' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _charge,
              style: TextStyle(color: context.palette.ink),
              decoration: dec('Starting from (Rs) *',
                  hint: 'e.g. 500',
                  icon: Icons.payments_outlined,
                  helper: 'Minimum/starting charge customers can expect'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Starting charge is required';
                }
                if (double.tryParse(v.trim()) == null) {
                  return 'Enter a valid amount';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final v in template.chargeSuggestions)
                FilterPill(
                  label: 'Rs ${formatNumber(v)}',
                  selected: _charge.text.trim() == v.toString(),
                  onTap: () => setState(() => _charge.text = v.toString()),
                ),
            ]),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.palette.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.build_outlined,
                          size: 18, color: context.palette.muted),
                      const SizedBox(width: 8),
                      Text(
                        'Services offered',
                        style: t.titleSmall?.copyWith(
                          color: context.palette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: context.palette.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${_serviceTokens().length} selected',
                          style: t.labelSmall?.copyWith(
                            color: context.palette.primarySoftText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (_serviceTokens().isNotEmpty)
                        TextButton(
                          onPressed: () => setState(() {
                            _offers.clear();
                            _desc.clear();
                            _descEdited = false;
                            _customServices.clear();
                            _customService.clear();
                          }),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tap services below or add your own. Your description updates automatically.',
                    style: t.bodySmall?.copyWith(color: context.palette.muted),
                  ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in predefinedChips)
                      FilterPill(
                        label: s,
                        selected: _hasService(s),
                        onTap: () => _toggleService(s, categoryName),
                      ),
                    for (final s in customChips)
                      FilterPill(
                        label: s,
                        selected: true,
                        onRemove: () => _removeCustomService(s, categoryName),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _customService,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addCustomService(categoryName),
                        decoration: dec(
                          'Add custom service',
                          hint: 'e.g. Emergency visit',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => _addCustomService(categoryName),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_step == 1) {
      final hasLocal = _localPhotoPath != null && _localPhotoPath!.isNotEmpty;
      final existingPhoto = _existing?.photoUrl;
      final hasExisting = !hasLocal && existingPhoto != null && existingPhoto.trim().isNotEmpty;

      return Form(
        key: _formKeys[1],
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            intro('Your profile & contact',
                'Add your name, photo and phone number so customers can trust and reach you.'),
            Text('Profile photo',
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700, color: context.palette.ink)),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: context.palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.palette.line),
                  image: hasLocal
                      ? DecorationImage(
                          image: FileImage(File(_localPhotoPath!)),
                          fit: BoxFit.cover)
                      : (hasExisting
                          ? DecorationImage(image: NetworkImage(existingPhoto), fit: BoxFit.cover)
                          : null),
                ),
                child: (!hasLocal && !hasExisting)
                    ? Icon(Icons.person_outline,
                        size: 40, color: context.palette.muted)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickPhoto,
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: Text((hasLocal || hasExisting) ? 'Change photo' : 'Choose photo'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.palette.ink,
                          side: BorderSide(color: context.palette.line),
                          minimumSize: const Size(0, 44),
                        ),
                      ),
                      if (hasExisting && _existing != null)
                        TextButton(
                          onPressed: () async {
                            final res = await ref.read(homeServiceRepositoryProvider).removeImage(_existing!.id);
                            if (!mounted) return;
                            res.fold((f) => _snack(f.displayMessage), (d) {
                              setState(() => _existing = d);
                              ref.invalidate(myHomeServicesProvider);
                              ref.invalidate(homeServicesProvider);
                            });
                          },
                          child: const Text('Remove current photo'),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        hasLocal
                            ? 'Photo selected. It will upload when you save.'
                            : hasExisting
                                ? 'Current photo stays unless you change or remove it.'
                                : 'Pick from camera or gallery (optional).',
                        style:
                            t.bodySmall?.copyWith(color: context.palette.muted),
                      ),
                    ]),
              ),
            ]),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              style: TextStyle(color: context.palette.ink),
              decoration: dec('Your name / business name *',
                  hint: 'e.g. Ramesh Shrestha', icon: Icons.badge_outlined),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              style: TextStyle(color: context.palette.ink),
              decoration: dec('Phone number *',
                  hint: '98XXXXXXXX', icon: Icons.phone_outlined),
              keyboardType: TextInputType.phone,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Phone number is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _whatsapp,
              style: TextStyle(color: context.palette.ink),
              decoration: dec('WhatsApp number (optional)',
                  hint: 'Same as phone if empty', icon: Icons.chat_outlined),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _desc,
              style: TextStyle(color: context.palette.ink),
              decoration: dec('Description',
                  hint: 'Generated from the services you selected',
                  icon: Icons.description_outlined,
                  helper:
                      'Generated from your selected services. You can edit it.'),
              maxLines: 5,
              minLines: 3,
              onChanged: (_) => _descEdited = true,
            ),
          ],
        ),
      );
    }

    // Step 3: location
    return Form(
      key: _formKeys[2],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          intro('Where do you work?',
              'Add your location so nearby customers can find you.'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: context.palette.line),
              borderRadius: BorderRadius.circular(14),
              color: context.palette.surface,
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.map_outlined, color: context.palette.muted),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Pin your location on the map *',
                        style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.palette.ink))),
              ]),
              const SizedBox(height: 8),
              Text(
                _lat.text.trim().isNotEmpty && _lng.text.trim().isNotEmpty
                    ? 'Location selected.'
                    : 'This helps people nearby discover your service. Location is required.',
                style: t.bodySmall?.copyWith(
                  color:
                      _lat.text.trim().isNotEmpty && _lng.text.trim().isNotEmpty
                          ? context.palette.verified
                          : context.palette.muted,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickOnMap,
                icon: const Icon(Icons.pin_drop_outlined),
                label: Text(_lat.text.trim().isNotEmpty
                    ? 'Change location'
                    : 'Pick location on map'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.palette.ink,
                  side: BorderSide(color: context.palette.line),
                  minimumSize: const Size(0, 44),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _city,
            style: TextStyle(color: context.palette.ink),
            decoration: dec('City / area',
                hint: 'e.g. Baneshwor', icon: Icons.location_city_outlined),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            style: TextStyle(color: context.palette.ink),
            decoration: dec('Address / landmark',
                hint: 'Street or nearby landmark', icon: Icons.place_outlined),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.line),
            ),
            child: Row(children: [
              Icon(Icons.info_outline, color: context.palette.muted),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                'Your service will be reviewed by admin before it appears publicly.',
                style: TextStyle(color: context.palette.muted),
              )),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StepMeta {
  const _StepMeta(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.steps});
  final int step;
  final List<_StepMeta> steps;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i == 0
                          ? Colors.transparent
                          : (i <= step
                              ? context.palette.ink
                              : context.palette.line),
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: i < step
                          ? context.palette.ink
                          : (i == step
                              ? context.palette.surface
                              : context.palette.surface),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i <= step
                            ? context.palette.ink
                            : context.palette.line,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      i < step ? Icons.check_rounded : steps[i].icon,
                      size: 16,
                      color: i < step
                          ? context.palette.canvas
                          : (i == step
                              ? context.palette.ink
                              : context.palette.muted),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i == steps.length - 1
                          ? Colors.transparent
                          : (i < step
                              ? context.palette.ink
                              : context.palette.line),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(
                  steps[i].label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: i == step ? FontWeight.w700 : FontWeight.w500,
                    color:
                        i == step ? context.palette.ink : context.palette.muted,
                  ),
                ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar(
      {required this.step,
      required this.saving,
      required this.editing,
      required this.onBack,
      required this.onSkip,
      required this.onNext});
  final int step;
  final bool saving;
  final bool editing;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final isLast = step == 2;

    Widget secondary(String label, VoidCallback? onPressed) => OutlinedButton(
          onPressed: saving ? null : onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: context.palette.ink,
            side: BorderSide(color: context.palette.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(label),
        );

    final nextLabel = isLast
        ? (editing ? 'Save changes' : 'Submit for approval')
        : 'Continue';

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        decoration: BoxDecoration(
          color: context.palette.canvas,
          border: Border(top: BorderSide(color: context.palette.line)),
        ),
        child: Row(children: [
          if (onBack != null) Expanded(child: secondary('Back', onBack)),
          if (onBack != null && onSkip != null) const SizedBox(width: 8),
          if (onSkip != null) Expanded(child: secondary('Skip', onSkip)),
          if (onBack != null || onSkip != null) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: saving ? null : onNext,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: context.palette.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: context.palette.primaryDisabled,
                disabledForegroundColor: context.palette.primarySoftText,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(nextLabel),
            ),
          ),
        ]),
      ),
    );
  }
}
