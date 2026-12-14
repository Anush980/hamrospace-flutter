import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/utils/image_pick.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';
import 'package:hamrospace/core/widgets/pin_map_picker.dart';
import 'package:latlong2/latlong.dart';

class AdminHomeServicesScreen extends ConsumerWidget {
  const AdminHomeServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Home Services (Admin)'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Providers'),
            Tab(text: 'Categories'),
            Tab(text: 'Templates'),
          ]),
        ),
        body: const TabBarView(
            children: [_ProvidersTab(), _CategoriesTab(), _TemplatesTab()]),
      ),
    );
  }
}

class _ProvidersTab extends ConsumerStatefulWidget {
  const _ProvidersTab();
  @override
  ConsumerState<_ProvidersTab> createState() => _ProvidersTabState();
}

class _ProvidersTabState extends ConsumerState<_ProvidersTab> {
  String _q = '';
  String _status = 'All';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminHomeServicesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProviderDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add provider'),
      ),
      body: async.when(
        data: (items) {
          final q = _q.trim().toLowerCase();
          final filtered = items.where((p) {
            final matchesQ = q.isEmpty || p.name.toLowerCase().contains(q) || p.categoryName.toLowerCase().contains(q) || (p.city ?? '').toLowerCase().contains(q) || p.phoneNumber.toLowerCase().contains(q);
            final st = (p.approvalStatus ?? 'APPROVED').toUpperCase();
            final matchesStatus = _status == 'All' || st == _status.toUpperCase();
            return matchesQ && matchesStatus;
          }).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Search providers by name, category, city, phone...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  isDense: true,
                  filled: true,
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final s in const ['All', 'PENDING', 'APPROVED', 'REJECTED'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(s == 'All' ? 'All' : s[0] + s.substring(1).toLowerCase()), selected: _status == s, onSelected: (_) => setState(() => _status = s)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const EmptyView(icon: Icons.handyman_outlined, title: 'No providers found', message: 'Add a provider or change filters.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final p = filtered[i];
                        final status = (p.approvalStatus ?? 'APPROVED').toUpperCase();
                        final color = switch (status) {
                          'APPROVED' => Colors.green,
                          'PENDING' => Colors.orange,
                          'REJECTED' => Colors.redAccent,
                          _ => Colors.grey,
                        };
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                CircleAvatar(
                                  backgroundImage: (p.photoUrl != null && p.photoUrl!.isNotEmpty) ? NetworkImage(p.photoUrl!) : null,
                                  child: (p.photoUrl == null || p.photoUrl!.isEmpty) ? const Icon(Icons.person_outline) : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text('${p.categoryName} • ${p.city ?? '-'} • ${p.phoneNumber}', style: Theme.of(context).textTheme.bodySmall),
                                ])),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                                  child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                                ),
                              ]),
                              if (p.rejectionReason != null && p.rejectionReason!.trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Rejection reason: ${p.rejectionReason!.trim()}',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.redAccent),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(spacing: 8, runSpacing: 8, children: [
                                if (status != 'APPROVED')
                                  OutlinedButton.icon(onPressed: () => _setStatus(context, ref, p, 'APPROVED'), icon: const Icon(Icons.check_circle_outline), label: const Text('Approve')),
                                if (status != 'REJECTED')
                                  OutlinedButton.icon(onPressed: () => _setStatus(context, ref, p, 'REJECTED'), icon: const Icon(Icons.cancel_outlined), label: const Text('Reject')),
                                OutlinedButton.icon(onPressed: () => _showProviderDialog(context, ref, existing: p), icon: const Icon(Icons.edit_outlined), label: const Text('Edit')),
                                OutlinedButton.icon(onPressed: () => _deleteProvider(context, ref, p), icon: const Icon(Icons.delete_outline), label: const Text('Delete')),
                              ]),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ]);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(failure: e is Failure ? e : Failure(type: FailureType.unknown, message: e.toString()), onRetry: () => ref.invalidate(adminHomeServicesProvider)),
      ),
    );
  }

  Future<void> _setStatus(BuildContext context, WidgetRef ref, HomeServiceProvider p, String status) async {
    final isReject = status == 'REJECTED';
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(isReject ? 'Reject ${p.name}?' : 'Approve ${p.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isReject
                  ? 'Provide a reason or message for the provider (they will see this in My Services and receive a notification).'
                  : 'Optional message to send to the provider with the approval notification.',
              style: Theme.of(c).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: isReject ? 'Rejection reason / message' : 'Message (optional)',
                hintText: isReject
                    ? 'e.g. Incomplete contact details or invalid service info'
                    : 'e.g. Welcome to HamroSpace Home Services!',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(isReject ? 'Reject' : 'Approve'),
          ),
        ],
      ),
    );
    final reason = ctrl.text.trim();
    ctrl.dispose();
    if (confirmed != true) return;
    final res = await ref.read(homeServiceRepositoryProvider).updateApproval(
          p.id,
          status,
          reason: reason.isEmpty ? null : reason,
        );
    if (!context.mounted) return;
    res.fold((f) => _snack(context, f.displayMessage), (_) {
      ref.invalidate(adminHomeServicesProvider);
      ref.invalidate(serviceCategoriesProvider);
      _snack(context, 'Provider ${status.toLowerCase()}');
    });
  }

  Future<void> _deleteProvider(BuildContext context, WidgetRef ref, HomeServiceProvider p) async {
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Delete provider?'),
      content: Text('Delete ${p.name}?'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete'))],
    ));
    if (ok != true) return;
    final res = await ref.read(homeServiceRepositoryProvider).deleteHomeService(p.id);
    res.fold((f) => _snack(context, f.displayMessage), (_) { ref.invalidate(adminHomeServicesProvider); _snack(context, 'Deleted'); });
  }

  Future<void> _showProviderDialog(BuildContext context, WidgetRef ref, {HomeServiceProvider? existing}) async {
    final cats = await ref.read(homeServiceRepositoryProvider).getAdminCategories();
    final categories = cats.fold((_) => <ServiceCategory>[], (d) => d);
    if (!context.mounted) return;
    if (categories.isEmpty) {
      _snack(context, 'Create a category first');
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _ProviderFormScreen(existing: existing, categories: categories),
      ),
    );
    if (saved == true) {
      ref.invalidate(adminHomeServicesProvider);
      ref.invalidate(serviceCategoriesProvider);
    }
  }
}

class _ProviderFormScreen extends ConsumerStatefulWidget {
  const _ProviderFormScreen({required this.categories, this.existing});
  final List<ServiceCategory> categories;
  final HomeServiceProvider? existing;

  @override
  ConsumerState<_ProviderFormScreen> createState() => _ProviderFormScreenState();
}

class _ProviderFormScreenState extends ConsumerState<_ProviderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String? _categoryId = widget.existing?.categoryId ?? widget.categories.first.id;
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _desc = TextEditingController(text: widget.existing?.description ?? '');
  late final _offers = TextEditingController(text: widget.existing?.servicesOffered ?? '');
  late final _charge = TextEditingController(text: widget.existing?.serviceCharge?.toStringAsFixed(0) ?? '');
  late final _phone = TextEditingController(text: widget.existing?.phoneNumber ?? '');
  late final _whatsapp = TextEditingController(text: widget.existing?.whatsappNumber ?? '');
  late final _address = TextEditingController(text: widget.existing?.address ?? '');
  late final _city = TextEditingController(text: widget.existing?.city ?? '');
  late final _lat = TextEditingController(text: widget.existing?.latitude?.toString() ?? '');
  late final _lng = TextEditingController(text: widget.existing?.longitude?.toString() ?? '');
  late final _photo = TextEditingController(text: widget.existing?.photoUrl ?? '');
  String? _localPhotoPath;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _desc, _offers, _charge, _phone, _whatsapp, _address, _city, _lat, _lng, _photo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await pickSingleImage(context, maxWidth: 1200, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() {
      _localPhotoPath = picked.path;
      // Keep URL field for actual saveable URL; local path is preview-only.
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      _snack(context, 'Please select a category');
      return;
    }
    setState(() => _saving = true);
    final body = {
      'categoryId': _categoryId,
      'name': _name.text.trim(),
      'photoUrl': _photo.text.trim().isEmpty ? null : _photo.text.trim(),
      'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      'servicesOffered': _offers.text.trim().isEmpty ? null : _offers.text.trim(),
      'serviceCharge': _charge.text.trim().isEmpty ? null : double.tryParse(_charge.text.trim()),
      'phoneNumber': _phone.text.trim(),
      'whatsappNumber': _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
      'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
      'city': _city.text.trim().isEmpty ? null : _city.text.trim(),
      'latitude': _lat.text.trim().isEmpty ? null : double.tryParse(_lat.text.trim()),
      'longitude': _lng.text.trim().isEmpty ? null : double.tryParse(_lng.text.trim()),
      'active': true,
    };
    final repo = ref.read(homeServiceRepositoryProvider);
    final res = widget.existing == null
        ? await repo.createHomeService(body)
        : await repo.updateHomeService(widget.existing!.id, body);
    if (!mounted) return;
    setState(() => _saving = false);
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _snack(context, widget.existing == null ? 'Provider added' : 'Provider updated');
        Navigator.pop(context, true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...children,
          ]),
        );

    InputDecoration dec(String label, {String? hint, IconData? icon}) => InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: icon == null ? null : Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
        );

    final photoUrl = _photo.text.trim();
    final hasLocal = _localPhotoPath != null && _localPhotoPath!.isNotEmpty;
    final hasNetwork = !hasLocal && photoUrl.isNotEmpty && (photoUrl.startsWith('http://') || photoUrl.startsWith('https://'));

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit provider' : 'Add provider'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            section('Basic info', [
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: _categoryId,
                decoration: dec('Service type *', icon: Icons.category_outlined),
                items: [for (final c in widget.categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (v) => setState(() => _categoryId = v),
                validator: (v) => v == null || v.isEmpty ? 'Select a category' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: dec('Provider name *', hint: 'e.g. Ramesh Shrestha', icon: Icons.person_outline),
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _desc,
                decoration: dec('Short description', hint: 'Tell users about this provider', icon: Icons.info_outline),
                maxLines: 3,
                minLines: 2,
              ),
            ]),

            section('Photo', [
              Row(children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    image: hasLocal
                        ? DecorationImage(image: FileImage(File(_localPhotoPath!)), fit: BoxFit.cover)
                        : hasNetwork
                            ? DecorationImage(image: NetworkImage(photoUrl), fit: BoxFit.cover)
                            : null,
                  ),
                  child: (!hasLocal && !hasNetwork)
                      ? Icon(Icons.person_outline, size: 36, color: cs.onSurfaceVariant)
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    OutlinedButton.icon(onPressed: _pickPhoto, icon: const Icon(Icons.add_a_photo_outlined), label: const Text('Choose photo')),
                    const SizedBox(height: 6),
                    Text('Preview from camera/gallery. Paste an image URL below to save it.', style: theme.textTheme.bodySmall),
                  ]),
                ),
              ]),

            ]),

            section('Services & pricing', [
              TextFormField(
                controller: _offers,
                decoration: dec('Services offered', hint: 'e.g. Wiring, fan installation, repair', icon: Icons.build_outlined),
                maxLines: 3,
                minLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _charge,
                decoration: dec('Service charge (Rs)', hint: 'e.g. 500', icon: Icons.payments_outlined),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ]),

            section('Contact', [
              TextFormField(
                controller: _phone,
                decoration: dec('Phone number *', hint: '98XXXXXXXX', icon: Icons.phone_outlined),
                keyboardType: TextInputType.phone,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone number is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _whatsapp,
                decoration: dec('WhatsApp number', hint: 'Same as phone if empty', icon: Icons.chat_outlined),
                keyboardType: TextInputType.phone,
              ),
            ]),

            section('Location', [
              OutlinedButton.icon(
                onPressed: () async {
                  final initialLat = double.tryParse(_lat.text.trim());
                  final initialLng = double.tryParse(_lng.text.trim());
                  await Navigator.of(context).push(
                    MaterialPageRoute(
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
                              if ((address ?? '').trim().isNotEmpty && _address.text.trim().isEmpty) {
                                _address.text = address!.trim();
                              }
                            });
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pick location on map'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _city,
                decoration: dec('City / Area', hint: 'e.g. Baneshwor', icon: Icons.location_city_outlined),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                decoration: dec('Address', hint: 'Full address', icon: Icons.place_outlined),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _lat,
                    decoration: dec('Latitude', hint: '27.7172'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _lng,
                    decoration: dec('Longitude', hint: '85.3240'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Text('Pick on map or enter coordinates so users nearby can find this provider.', style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ]),

            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEdit ? 'Save changes' : 'Add provider'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _CategoriesTab extends ConsumerWidget {
  const _CategoriesTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminServiceCategoriesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: async.when(
        data: (items) => items.isEmpty
            ? const EmptyView(icon: Icons.category_outlined, title: 'No categories', message: 'Add service types like Electrician, Plumber.')
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final c = items[i];
                  return ListTile(
                    tileColor: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    title: Text(c.name),
                    subtitle: Text(c.description ?? c.iconKey ?? ''),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _showCategoryDialog(context, ref, existing: c)),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref, c)),
                    ]),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(failure: e is Failure ? e : Failure(type: FailureType.unknown, message: e.toString()), onRetry: () => ref.invalidate(adminServiceCategoriesProvider)),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, ServiceCategory c) async {
    final ok = await showDialog<bool>(context: context, builder: (cxt) => AlertDialog(
      title: const Text('Delete category?'),
      content: Text('Delete ${c.name}?'),
      actions: [TextButton(onPressed: () => Navigator.pop(cxt, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(cxt, true), child: const Text('Delete'))],
    ));
    if (ok != true) return;
    final res = await ref.read(homeServiceRepositoryProvider).deleteCategory(c.id);
    res.fold((f) => _snack(context, f.displayMessage), (_) { ref.invalidate(adminServiceCategoriesProvider); ref.invalidate(serviceCategoriesProvider); _snack(context, 'Deleted'); });
  }

  Future<void> _showCategoryDialog(BuildContext context, WidgetRef ref, {ServiceCategory? existing}) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final icon = TextEditingController(text: existing?.iconKey ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    final saved = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(existing == null ? 'Add category' : 'Edit category'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name (e.g. Electrician)')),
        TextField(controller: icon, decoration: const InputDecoration(labelText: 'Icon key (optional)')),
        TextField(controller: desc, decoration: const InputDecoration(labelText: 'Description')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save'))],
    ));
    if (saved != true) return;
    final body = {'name': name.text.trim(), 'iconKey': icon.text.trim().isEmpty ? null : icon.text.trim(), 'description': desc.text.trim().isEmpty ? null : desc.text.trim(), 'active': true};
    final res = existing == null
        ? await ref.read(homeServiceRepositoryProvider).createCategory(body)
        : await ref.read(homeServiceRepositoryProvider).updateCategory(existing.id, body);
    if (!context.mounted) return;
    res.fold((f) => _snack(context, f.displayMessage), (_) { ref.invalidate(adminServiceCategoriesProvider); ref.invalidate(serviceCategoriesProvider); _snack(context, 'Saved'); });
  }
}

class _TemplatesTab extends ConsumerStatefulWidget {
  const _TemplatesTab();

  @override
  ConsumerState<_TemplatesTab> createState() => _TemplatesTabState();
}

class _TemplatesTabState extends ConsumerState<_TemplatesTab> {
  String? _filterCategoryId;

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(adminServiceTemplatesProvider);
    final categories =
        ref.watch(adminServiceCategoriesProvider).valueOrNull ?? const [];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTemplateDialog(context, ref, categories),
        icon: const Icon(Icons.add),
        label: const Text('Add template'),
      ),
      body: templatesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          failure: e is Failure
              ? e
              : Failure(type: FailureType.unknown, message: e.toString()),
          onRetry: () => ref.invalidate(adminServiceTemplatesProvider),
        ),
        data: (items) {
          final filtered = _filterCategoryId == null
              ? items
              : items.where((t) => t.categoryId == _filterCategoryId).toList();
          return Column(
            children: [
              if (categories.isNotEmpty)
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All'),
                          selected: _filterCategoryId == null,
                          onSelected: (_) =>
                              setState(() => _filterCategoryId = null),
                        ),
                      ),
                      for (final c in categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.name),
                            selected: _filterCategoryId == c.id,
                            onSelected: (_) =>
                                setState(() => _filterCategoryId = c.id),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: filtered.isEmpty
                    ? const EmptyView(
                        icon: Icons.build_outlined,
                        title: 'No service templates',
                        message:
                            'Add predefined services so providers can pick them easily.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final tpl = filtered[i];
                          return Card(
                            child: ListTile(
                              title: Text(tpl.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                '${tpl.categoryName} · ${tpl.active ? 'Active' : 'Hidden'}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _showTemplateDialog(
                                      context,
                                      ref,
                                      categories,
                                      existing: tpl,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        _deleteTemplate(context, ref, tpl),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteTemplate(
      BuildContext context, WidgetRef ref, ServiceOfferingTemplate tpl) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete template?'),
        content: Text('Delete "${tpl.name}" from ${tpl.categoryName}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    final res =
        await ref.read(homeServiceRepositoryProvider).deleteTemplate(tpl.id);
    if (!context.mounted) return;
    res.fold((f) => _snack(context, f.displayMessage), (_) {
      ref.invalidate(adminServiceTemplatesProvider);
      ref.invalidate(serviceOfferingTemplatesProvider);
      _snack(context, 'Template deleted');
    });
  }

  Future<void> _showTemplateDialog(
    BuildContext context,
    WidgetRef ref,
    List<ServiceCategory> categories, {
    ServiceOfferingTemplate? existing,
  }) async {
    if (categories.isEmpty) {
      _snack(context, 'Create a category first');
      return;
    }
    var categoryId = existing?.categoryId ?? _filterCategoryId ?? categories.first.id;
    var active = existing?.active ?? true;
    final name = TextEditingController(text: existing?.name ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Add template' : 'Edit template'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final cat in categories)
                    DropdownMenuItem(value: cat.id, child: Text(cat.name))
                ],
                onChanged: (v) {
                  if (v != null) setLocal(() => categoryId = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                    labelText: 'Service name (e.g. Pipe leak repair)'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: active,
                onChanged: (v) => setLocal(() => active = v),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    final trimmed = name.text.trim();
    name.dispose();
    if (saved != true || trimmed.isEmpty) return;
    final body = {
      'categoryId': categoryId,
      'name': trimmed,
      'active': active,
    };
    final res = existing == null
        ? await ref.read(homeServiceRepositoryProvider).createTemplate(body)
        : await ref
            .read(homeServiceRepositoryProvider)
            .updateTemplate(existing.id, body);
    if (!context.mounted) return;
    res.fold((f) => _snack(context, f.displayMessage), (_) {
      ref.invalidate(adminServiceTemplatesProvider);
      ref.invalidate(serviceOfferingTemplatesProvider);
      _snack(context, 'Template saved');
    });
  }
}

void _snack(BuildContext context, String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
