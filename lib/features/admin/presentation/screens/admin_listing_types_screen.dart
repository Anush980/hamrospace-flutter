import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/admin/presentation/providers/admin_providers.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/listing/data/models/listing_metadata_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';

class AdminListingTypesScreen extends ConsumerStatefulWidget {
  const AdminListingTypesScreen({super.key});

  @override
  ConsumerState<AdminListingTypesScreen> createState() =>
      _AdminListingTypesScreenState();
}

class _AdminListingTypesScreenState extends ConsumerState<AdminListingTypesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        title: const Text('Listing Metadata'),
        backgroundColor: p.canvas,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _invalidateMetadata(ref),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Column(
            children: [
              TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: p.primary,
                indicatorWeight: 2.5,
                labelColor: p.ink,
                unselectedLabelColor: p.muted,
                dividerColor: Colors.transparent,
                labelStyle: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
                unselectedLabelStyle: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
                tabs: const [
                  Tab(text: 'Types'),
                  Tab(text: 'Specifications'),
                  Tab(text: 'Type specs'),
                  Tab(text: 'Type amenities'),
                ],
              ),
              Divider(height: 1, color: p.line),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _TypesTab(),
          _SpecificationsTab(),
          _TypeSpecificationsTab(),
          _TypeAmenitiesTab(),
        ],
      ),
    );
  }
}

void _invalidateMetadata(WidgetRef ref, {String? listingTypeId}) {
  ref.invalidate(adminListingTypesProvider);
  ref.invalidate(listingTypesProvider);
  ref.invalidate(adminSpecificationsProvider);
  ref.invalidate(adminAmenitiesProvider);
  ref.invalidate(amenitiesProvider);
  if (listingTypeId != null) {
    ref.invalidate(adminListingTypeSpecificationsProvider(listingTypeId));
    ref.invalidate(adminListingTypeAmenitiesProvider(listingTypeId));
    ref.invalidate(listingFormConfigProvider(listingTypeId));
  } else {
    ref.invalidate(adminListingTypeSpecificationsProvider);
    ref.invalidate(adminListingTypeAmenitiesProvider);
    ref.invalidate(listingFormConfigProvider);
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Failure _asFailure(Object e) =>
    e is Failure ? e : Failure(type: FailureType.unknown, message: e.toString());

Future<bool?> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) {
  final p = context.palette;
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: p.error)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

class _MetadataCard extends StatelessWidget {
  const _MetadataCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: child,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {this.tone});
  final String label;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = tone ?? p.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

InputDecoration _fieldDecoration(BuildContext context, String label) =>
    InputDecoration(
      labelText: label,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    );

// ── Types ────────────────────────────────────────────────────────────────────

class _TypesTab extends ConsumerWidget {
  const _TypesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typesAsync = ref.watch(adminListingTypesProvider);
    return typesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        failure: _asFailure(e),
        onRetry: () => ref.invalidate(adminListingTypesProvider),
      ),
      data: (types) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${types.length} listing type${types.length == 1 ? '' : 's'}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showTypeDialog(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add type'),
                ),
              ],
            ),
          ),
          Expanded(
            child: types.isEmpty
                ? const EmptyView(
                    icon: Icons.category_outlined,
                    title: 'No listing types',
                    message: 'Create a listing type so hosts can post listings.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                    itemCount: types.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _TypeCard(type: types[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showTypeDialog(
    BuildContext context,
    WidgetRef ref, {
    ListingTypeDefinition? existing,
  }) async {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final iconCtrl = TextEditingController(text: existing?.icon ?? '');
    final purposes = <ListingPurpose>{
      ...?existing?.allowedPurposes,
      if (existing == null) ListingPurpose.forRent,
    };
    var active = existing?.active ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add listing type' : 'Edit listing type'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _fieldDecoration(ctx, 'Code (e.g. ROOM) *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: _fieldDecoration(ctx, 'Name *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: iconCtrl,
                  decoration: _fieldDecoration(ctx, 'Icon (optional)'),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Allowed purposes *',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final purpose in ListingPurpose.values)
                      FilterChip(
                        label: Text(purpose.label),
                        selected: purposes.contains(purpose),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            purposes.add(purpose);
                          } else {
                            purposes.remove(purpose);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: active,
                  onChanged: (v) => setState(() => active = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (codeCtrl.text.trim().isEmpty ||
                    nameCtrl.text.trim().isEmpty ||
                    purposes.isEmpty) {
                  _snack(ctx, 'Code, name and at least one purpose are required');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final code = codeCtrl.text.trim().toUpperCase();
    final name = nameCtrl.text.trim();
    final icon = iconCtrl.text.trim();
    codeCtrl.dispose();
    nameCtrl.dispose();
    iconCtrl.dispose();
    if (saved != true || !context.mounted) return;

    final body = ListingMetadataModel.listingTypeBody(
      code: code,
      name: name,
      icon: icon,
      allowedPurposes: purposes.toList(),
      active: active,
    );
    final repo = ref.read(listingMetadataRepositoryProvider);
    final res = existing == null
        ? await repo.createListingType(body)
        : await repo.updateListingType(existing.id, body);
    if (!context.mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _invalidateMetadata(ref);
        _snack(
          context,
          existing == null ? 'Listing type created' : 'Listing type updated',
        );
      },
    );
  }
}

class _TypeCard extends ConsumerWidget {
  const _TypeCard({required this.type});
  final ListingTypeDefinition type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return _MetadataCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  type.name,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              _Badge(type.code),
              const SizedBox(width: 6),
              _Badge(
                type.active ? 'ACTIVE' : 'INACTIVE',
                tone: type.active ? p.verified : p.error,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Purposes: ${type.allowedPurposes.map((e) => e.label).join(', ')}',
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
          if ((type.icon ?? '').trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Icon: ${type.icon}',
                style: t.bodySmall?.copyWith(color: p.muted),
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () =>
                    const _TypesTab()._showTypeDialog(context, ref, existing: type),
                child: const Text('Edit'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final res = await ref
                      .read(listingMetadataRepositoryProvider)
                      .toggleListingTypeActive(type.id);
                  if (!context.mounted) return;
                  res.fold(
                    (f) => _snack(context, f.displayMessage),
                    (_) {
                      _invalidateMetadata(ref);
                      _snack(context, type.active ? 'Listing type disabled' : 'Listing type enabled');
                    },
                  );
                },
                child: Text(type.active ? 'Disable' : 'Enable'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: 'Delete listing type?',
                    message:
                        'Disable "${type.name}"? Existing listings stay loadable and editable, but new listings cannot use it.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  );
                  if (ok != true || !context.mounted) return;
                  final res = await ref
                      .read(listingMetadataRepositoryProvider)
                      .disableListingType(type.id);
                  if (!context.mounted) return;
                  res.fold(
                    (f) => _snack(context, f.displayMessage),
                    (_) {
                      _invalidateMetadata(ref);
                      _snack(context, 'Listing type disabled');
                    },
                  );
                },
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Specifications ───────────────────────────────────────────────────────────

class _SpecificationsTab extends ConsumerWidget {
  const _SpecificationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final specsAsync = ref.watch(adminSpecificationsProvider);
    return specsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        failure: _asFailure(e),
        onRetry: () => ref.invalidate(adminSpecificationsProvider),
      ),
      data: (specs) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${specs.length} specification${specs.length == 1 ? '' : 's'}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showSpecificationDialog(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add spec'),
                ),
              ],
            ),
          ),
          Expanded(
            child: specs.isEmpty
                ? const EmptyView(
                    icon: Icons.tune_rounded,
                    title: 'No specifications',
                    message: 'Create specifications that listing types can use.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                    itemCount: specs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _SpecificationCard(spec: specs[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSpecificationDialog(
    BuildContext context,
    WidgetRef ref, {
    SpecificationDefinition? existing,
  }) async {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final iconCtrl = TextEditingController(text: existing?.icon ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? '');
    final optionsCtrl =
        TextEditingController(text: existing?.options.join(', ') ?? '');
    var inputType = existing?.inputType ?? SpecInputType.number;
    var active = existing?.active ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(
            existing == null ? 'Add specification' : 'Edit specification',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeCtrl,
                  decoration: _fieldDecoration(ctx, 'Code (e.g. bedrooms) *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: _fieldDecoration(ctx, 'Name *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<SpecInputType>(
                  initialValue: inputType,
                  decoration: _fieldDecoration(ctx, 'Input type *'),
                  items: [
                    for (final value in SpecInputType.values)
                      DropdownMenuItem(
                        value: value,
                        child: Text(value.label),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    if (v != null) inputType = v;
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: unitCtrl,
                  decoration: _fieldDecoration(ctx, 'Unit (optional)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: iconCtrl,
                  decoration: _fieldDecoration(ctx, 'Icon (optional)'),
                ),
                if (inputType == SpecInputType.select) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: optionsCtrl,
                    maxLines: 3,
                    decoration: _fieldDecoration(
                      ctx,
                      'Options (comma or newline separated) *',
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: active,
                  onChanged: (v) => setState(() => active = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final options = optionsCtrl.text
                    .split(RegExp(r'[,\n]'))
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                if (codeCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) {
                  _snack(ctx, 'Code and name are required');
                  return;
                }
                if (inputType == SpecInputType.select && options.isEmpty) {
                  _snack(ctx, 'Choice specifications require options');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final code = codeCtrl.text.trim().toLowerCase();
    final name = nameCtrl.text.trim();
    final icon = iconCtrl.text.trim();
    final unit = unitCtrl.text.trim();
    final options = optionsCtrl.text
        .split(RegExp(r'[,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    codeCtrl.dispose();
    nameCtrl.dispose();
    iconCtrl.dispose();
    unitCtrl.dispose();
    optionsCtrl.dispose();
    if (saved != true || !context.mounted) return;

    final body = ListingMetadataModel.specificationBody(
      code: code,
      name: name,
      inputType: inputType,
      icon: icon,
      unit: unit,
      options: options,
      active: active,
    );
    final repo = ref.read(listingMetadataRepositoryProvider);
    final res = existing == null
        ? await repo.createSpecification(body)
        : await repo.updateSpecification(existing.id, body);
    if (!context.mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _invalidateMetadata(ref);
        _snack(
          context,
          existing == null ? 'Specification created' : 'Specification updated',
        );
      },
    );
  }
}

class _SpecificationCard extends ConsumerWidget {
  const _SpecificationCard({required this.spec});
  final SpecificationDefinition spec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return _MetadataCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  spec.name,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              _Badge(spec.code),
              const SizedBox(width: 6),
              _Badge(spec.inputType.label),
              const SizedBox(width: 6),
              _Badge(
                spec.active ? 'ACTIVE' : 'INACTIVE',
                tone: spec.active ? p.verified : p.error,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              if ((spec.unit ?? '').isNotEmpty) 'Unit: ${spec.unit}',
              if (spec.options.isNotEmpty) 'Options: ${spec.options.join(', ')}',
            ].join(' • '),
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => const _SpecificationsTab()
                    ._showSpecificationDialog(context, ref, existing: spec),
                child: const Text('Edit'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final res = await ref
                      .read(listingMetadataRepositoryProvider)
                      .toggleSpecificationActive(spec.id);
                  if (!context.mounted) return;
                  res.fold(
                    (f) => _snack(context, f.displayMessage),
                    (_) {
                      _invalidateMetadata(ref);
                      _snack(
                        context,
                        spec.active
                            ? 'Specification disabled'
                            : 'Specification enabled',
                      );
                    },
                  );
                },
                child: Text(spec.active ? 'Disable' : 'Enable'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: 'Delete specification?',
                    message:
                        'Disable "${spec.name}"? Existing listing values are preserved, but new listings cannot use it.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  );
                  if (ok != true || !context.mounted) return;
                  final res = await ref
                      .read(listingMetadataRepositoryProvider)
                      .disableSpecification(spec.id);
                  if (!context.mounted) return;
                  res.fold(
                    (f) => _snack(context, f.displayMessage),
                    (_) {
                      _invalidateMetadata(ref);
                      _snack(context, 'Specification disabled');
                    },
                  );
                },
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Type ↔ Specifications ────────────────────────────────────────────────────

class _TypeSpecificationsTab extends ConsumerStatefulWidget {
  const _TypeSpecificationsTab();

  @override
  ConsumerState<_TypeSpecificationsTab> createState() =>
      _TypeSpecificationsTabState();
}

class _TypeSpecificationsTabState
    extends ConsumerState<_TypeSpecificationsTab> {
  String? _selectedTypeId;

  @override
  Widget build(BuildContext context) {
    final typesAsync = ref.watch(adminListingTypesProvider);
    final specsAsync = ref.watch(adminSpecificationsProvider);
    return typesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        failure: _asFailure(e),
        onRetry: () => ref.invalidate(adminListingTypesProvider),
      ),
      data: (types) {
        if (types.isEmpty) {
          return const EmptyView(
            icon: Icons.category_outlined,
            title: 'No listing types',
            message: 'Create a listing type first.',
          );
        }
        final selected = types.firstWhere(
          (t) => t.id == _selectedTypeId,
          orElse: () => types.first,
        );
        final linksAsync = ref
            .watch(adminListingTypeSpecificationsProvider(selected.id));
        final allSpecs = specsAsync.valueOrNull ?? const <SpecificationDefinition>[];
        return Column(
          children: [
            _TypeSelector(
              types: types,
              selected: selected,
              onChanged: (id) => setState(() => _selectedTypeId = id),
              action: FilledButton.icon(
                onPressed: specsAsync.isLoading
                    ? null
                    : () => _showLinkDialog(context, selected, allSpecs),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Link spec'),
              ),
            ),
            Expanded(
              child: linksAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(
                  failure: _asFailure(e),
                  onRetry: () => ref.invalidate(
                    adminListingTypeSpecificationsProvider(selected.id),
                  ),
                ),
                data: (links) => links.isEmpty
                    ? const EmptyView(
                        icon: Icons.link_off_rounded,
                        title: 'No linked specifications',
                        message:
                            'Specifications linked to this type appear on the listing form.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                        itemCount: links.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _SpecLinkCard(
                          link: links[i],
                          typeId: selected.id,
                          spec: _findSpec(allSpecs, links[i].specificationId),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  SpecificationDefinition? _findSpec(
    List<SpecificationDefinition> specs,
    String id,
  ) {
    for (final s in specs) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<void> _showLinkDialog(
    BuildContext context,
    ListingTypeDefinition type,
    List<SpecificationDefinition> allSpecs,
  ) async {
    if (allSpecs.isEmpty) {
      _snack(context, 'Create a specification first');
      return;
    }
    final existing = await ref.read(
      adminListingTypeSpecificationsProvider(type.id).future,
    );
    if (!context.mounted) return;
    final linkedIds = existing.map((l) => l.specificationId).toSet();
    final choices = allSpecs.where((s) => !linkedIds.contains(s.id)).toList();
    if (choices.isEmpty) {
      _snack(context, 'All specifications are already linked to ${type.name}');
      return;
    }
    var specId = choices.first.id;
    var required = false;
    var highlight = false;
    final orderCtrl = TextEditingController(text: '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Link spec to ${type.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: specId,
                  isExpanded: true,
                  decoration: _fieldDecoration(ctx, 'Specification *'),
                  items: [
                    for (final s in choices)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.name} (${s.code})'),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    if (v != null) specId = v;
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: orderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(ctx, 'Display order'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Required'),
                  value: required,
                  onChanged: (v) => setState(() => required = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Highlight'),
                  value: highlight,
                  onChanged: (v) => setState(() => highlight = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Link'),
            ),
          ],
        ),
      ),
    );
    final order = int.tryParse(orderCtrl.text.trim()) ?? 0;
    orderCtrl.dispose();
    if (ok != true || !context.mounted) return;

    final res = await ref
        .read(listingMetadataRepositoryProvider)
        .linkSpecification(
          type.id,
          ListingMetadataModel.specLinkBody(
            listingTypeId: type.id,
            specificationId: specId,
            required: required,
            highlight: highlight,
            displayOrder: order,
          ),
        );
    if (!context.mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _invalidateMetadata(ref, listingTypeId: type.id);
        _snack(context, 'Specification linked');
      },
    );
  }
}

class _SpecLinkCard extends ConsumerWidget {
  const _SpecLinkCard({
    required this.link,
    required this.typeId,
    required this.spec,
  });

  final ListingTypeSpecificationLink link;
  final String typeId;
  final SpecificationDefinition? spec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final name = link.specificationName ?? spec?.name ?? link.specificationId;
    final code = link.specificationCode ?? spec?.code ?? '';
    return _MetadataCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (code.isNotEmpty) _Badge(code),
              const SizedBox(width: 6),
              _Badge('ORDER ${link.displayOrder}'),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              if (link.required) _Badge('REQUIRED', tone: p.primary),
              if (link.highlight) _Badge('HIGHLIGHT', tone: p.verified),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _showEditDialog(context, ref),
                child: const Text('Edit link'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: 'Unlink specification?',
                    message: 'Remove "$name" from this listing type?',
                    confirmLabel: 'Unlink',
                    destructive: true,
                  );
                  if (ok != true || !context.mounted) return;
                  final res = await ref
                      .read(listingMetadataRepositoryProvider)
                      .unlinkSpecification(link.id);
                  if (!context.mounted) return;
                  res.fold(
                    (f) => _snack(context, f.displayMessage),
                    (_) {
                      _invalidateMetadata(ref, listingTypeId: typeId);
                      _snack(context, 'Specification unlinked');
                    },
                  );
                },
                child: const Text('Unlink'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref) async {
    var required = link.required;
    var highlight = link.highlight;
    final orderCtrl = TextEditingController(text: '${link.displayOrder}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(
            'Edit link: ${link.specificationName ?? spec?.name ?? ''}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: orderCtrl,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(ctx, 'Display order'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Required'),
                value: required,
                onChanged: (v) => setState(() => required = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Highlight'),
                value: highlight,
                onChanged: (v) => setState(() => highlight = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final order = int.tryParse(orderCtrl.text.trim()) ?? 0;
    orderCtrl.dispose();
    if (ok != true || !context.mounted) return;

    final res = await ref
        .read(listingMetadataRepositoryProvider)
        .updateSpecificationLink(
          link.id,
          ListingMetadataModel.specLinkBody(
            listingTypeId: link.listingTypeId.isNotEmpty
                ? link.listingTypeId
                : typeId,
            specificationId: link.specificationId,
            required: required,
            highlight: highlight,
            displayOrder: order,
          ),
        );
    if (!context.mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _invalidateMetadata(ref, listingTypeId: typeId);
        _snack(context, 'Specification link updated');
      },
    );
  }
}

// ── Type ↔ Amenities ─────────────────────────────────────────────────────────

class _TypeAmenitiesTab extends ConsumerStatefulWidget {
  const _TypeAmenitiesTab();

  @override
  ConsumerState<_TypeAmenitiesTab> createState() => _TypeAmenitiesTabState();
}

class _TypeAmenitiesTabState extends ConsumerState<_TypeAmenitiesTab> {
  String? _selectedTypeId;

  @override
  Widget build(BuildContext context) {
    final typesAsync = ref.watch(adminListingTypesProvider);
    final amenitiesAsync = ref.watch(adminAmenitiesProvider);
    return typesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        failure: _asFailure(e),
        onRetry: () => ref.invalidate(adminListingTypesProvider),
      ),
      data: (types) {
        if (types.isEmpty) {
          return const EmptyView(
            icon: Icons.category_outlined,
            title: 'No listing types',
            message: 'Create a listing type first.',
          );
        }
        final selected = types.firstWhere(
          (t) => t.id == _selectedTypeId,
          orElse: () => types.first,
        );
        final linksAsync =
            ref.watch(adminListingTypeAmenitiesProvider(selected.id));
        final allAmenities = amenitiesAsync.valueOrNull ?? const <Amenity>[];
        return Column(
          children: [
            _TypeSelector(
              types: types,
              selected: selected,
              onChanged: (id) => setState(() => _selectedTypeId = id),
              action: FilledButton.icon(
                onPressed: amenitiesAsync.isLoading
                    ? null
                    : () => _showLinkDialog(context, selected, allAmenities),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Link amenity'),
              ),
            ),
            Expanded(
              child: linksAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(
                  failure: _asFailure(e),
                  onRetry: () => ref.invalidate(
                    adminListingTypeAmenitiesProvider(selected.id),
                  ),
                ),
                data: (links) => links.isEmpty
                    ? const EmptyView(
                        icon: Icons.link_off_rounded,
                        title: 'No linked amenities',
                        message:
                            'When no amenities are linked, all active amenities are allowed for this type.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                        itemCount: links.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _AmenityLinkCard(
                          link: links[i],
                          typeId: selected.id,
                          amenity: _findAmenity(
                            allAmenities,
                            links[i].amenityId,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Amenity? _findAmenity(List<Amenity> amenities, String id) {
    for (final a in amenities) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> _showLinkDialog(
    BuildContext context,
    ListingTypeDefinition type,
    List<Amenity> allAmenities,
  ) async {
    if (allAmenities.isEmpty) {
      _snack(context, 'No active amenities available');
      return;
    }
    final existing = await ref.read(
      adminListingTypeAmenitiesProvider(type.id).future,
    );
    if (!context.mounted) return;
    final linkedIds = existing.map((l) => l.amenityId).toSet();
    final choices =
        allAmenities.where((a) => !linkedIds.contains(a.id)).toList();
    if (choices.isEmpty) {
      _snack(context, 'All amenities are already linked to ${type.name}');
      return;
    }
    var amenityId = choices.first.id;
    final orderCtrl = TextEditingController(text: '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Link amenity to ${type.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: amenityId,
                  isExpanded: true,
                  decoration: _fieldDecoration(ctx, 'Amenity *'),
                  items: [
                    for (final a in choices)
                      DropdownMenuItem(value: a.id, child: Text(a.name)),
                  ],
                  onChanged: (v) => setState(() {
                    if (v != null) amenityId = v;
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: orderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(ctx, 'Display order'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Link'),
            ),
          ],
        ),
      ),
    );
    final order = int.tryParse(orderCtrl.text.trim()) ?? 0;
    orderCtrl.dispose();
    if (ok != true || !context.mounted) return;

    final res = await ref
        .read(listingMetadataRepositoryProvider)
        .linkAmenity(
          type.id,
          ListingMetadataModel.amenityLinkBody(
            listingTypeId: type.id,
            amenityId: amenityId,
            displayOrder: order,
          ),
        );
    if (!context.mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _invalidateMetadata(ref, listingTypeId: type.id);
        _snack(context, 'Amenity linked');
      },
    );
  }
}

class _AmenityLinkCard extends ConsumerWidget {
  const _AmenityLinkCard({
    required this.link,
    required this.typeId,
    required this.amenity,
  });

  final ListingTypeAmenityLink link;
  final String typeId;
  final Amenity? amenity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final name = link.amenityName ?? amenity?.name ?? link.amenityId;
    return _MetadataCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              _Badge('ORDER ${link.displayOrder}'),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _showEditDialog(context, ref),
                child: const Text('Edit link'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: 'Unlink amenity?',
                    message: 'Remove "$name" from this listing type?',
                    confirmLabel: 'Unlink',
                    destructive: true,
                  );
                  if (ok != true || !context.mounted) return;
                  final res = await ref
                      .read(listingMetadataRepositoryProvider)
                      .unlinkAmenity(link.id);
                  if (!context.mounted) return;
                  res.fold(
                    (f) => _snack(context, f.displayMessage),
                    (_) {
                      _invalidateMetadata(ref, listingTypeId: typeId);
                      _snack(context, 'Amenity unlinked');
                    },
                  );
                },
                child: const Text('Unlink'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref) async {
    final orderCtrl = TextEditingController(text: '${link.displayOrder}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit link: ${link.amenityName ?? amenity?.name ?? ''}'),
        content: TextField(
          controller: orderCtrl,
          keyboardType: TextInputType.number,
          decoration: _fieldDecoration(ctx, 'Display order'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final order = int.tryParse(orderCtrl.text.trim()) ?? 0;
    orderCtrl.dispose();
    if (ok != true || !context.mounted) return;

    final res = await ref
        .read(listingMetadataRepositoryProvider)
        .updateAmenityLink(
          link.id,
          ListingMetadataModel.amenityLinkBody(
            listingTypeId: link.listingTypeId.isNotEmpty
                ? link.listingTypeId
                : typeId,
            amenityId: link.amenityId,
            displayOrder: order,
          ),
        );
    if (!context.mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        _invalidateMetadata(ref, listingTypeId: typeId);
        _snack(context, 'Amenity link updated');
      },
    );
  }
}

// ── Shared type selector ─────────────────────────────────────────────────────

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({
    required this.types,
    required this.selected,
    required this.onChanged,
    required this.action,
  });

  final List<ListingTypeDefinition> types;
  final ListingTypeDefinition selected;
  final ValueChanged<String> onChanged;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey(selected.id),
              initialValue: selected.id,
              isExpanded: true,
              decoration: _fieldDecoration(context, 'Listing type'),
              items: [
                for (final t in types)
                  DropdownMenuItem(
                    value: t.id,
                    child: Text(
                      '${t.name} (${t.code})${t.active ? '' : ' • inactive'}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
          const SizedBox(width: 10),
          action,
        ],
      ),
    );
  }
}
