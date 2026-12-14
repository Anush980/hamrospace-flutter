import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';

class MyHomeServicesScreen extends ConsumerWidget {
  const MyHomeServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myHomeServicesProvider);
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(title: const Text('My home services')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'myHomeServicesOffer',
        onPressed: () async {
          ref.read(editingHomeServiceProvider.notifier).state = null;
          await context.push(AppRoutes.submitHomeService);
          ref.invalidate(myHomeServicesProvider);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Offer service'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          failure: e is Failure
              ? e
              : Failure(type: FailureType.unknown, message: e.toString()),
          onRetry: () => ref.invalidate(myHomeServicesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyView(
              icon: Icons.handyman_outlined,
              title: 'No services submitted yet',
              message:
                  'Offer plumbing, electrical, cleaning, or other home services to reach residents nearby.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myHomeServicesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _MyServiceCard(
                service: items[i],
                palette: p,
                onEdit: () async {
                  final editing = ref.read(editingHomeServiceProvider.notifier);
                  editing.state = items[i];
                  await context.push(AppRoutes.submitHomeService,
                      extra: items[i]);
                  editing.state = null;
                  ref.invalidate(myHomeServicesProvider);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MyServiceCard extends ConsumerStatefulWidget {
  const _MyServiceCard({
    required this.service,
    required this.palette,
    required this.onEdit,
  });
  final HomeServiceProvider service;
  final AppPalette palette;
  final VoidCallback onEdit;

  @override
  ConsumerState<_MyServiceCard> createState() => _MyServiceCardState();
}

class _MyServiceCardState extends ConsumerState<_MyServiceCard> {
  bool _busy = false;

  HomeServiceProvider get service => widget.service;
  AppPalette get palette => widget.palette;

  Future<void> _toggleActive() async {
    if (_busy) return;
    final activating = !service.active;
    final approved = (service.approvalStatus ?? '').toUpperCase() == 'APPROVED';
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            activating ? 'Mark service active?' : 'Mark service inactive?'),
        content: Text(
          activating
              ? (approved
                  ? 'Your service will appear in public search again.'
                  : 'Your service will be active. It will appear publicly once approved.')
              : 'Your service will be hidden from public search. You can reactivate it anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: activating
                ? null
                : FilledButton.styleFrom(backgroundColor: palette.error),
            child: Text(activating ? 'Mark active' : 'Mark inactive'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final res = await ref
        .read(homeServiceRepositoryProvider)
        .toggleMyHomeServiceActive(service.id);
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      (f) => messenger.showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (_) {
        ref.invalidate(myHomeServicesProvider);
        ref.invalidate(homeServicesProvider);
        messenger.showSnackBar(
          SnackBar(
            content: Text(activating
                ? 'Service marked active.'
                : 'Service marked inactive.'),
          ),
        );
      },
    );
  }

  Future<void> _delete() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete service?'),
        content: Text(
            'Remove "${service.name}" from your home services? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: palette.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final res = await ref
        .read(homeServiceRepositoryProvider)
        .deleteMyHomeService(service.id);
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      (f) => messenger.showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (_) {
        ref.invalidate(myHomeServicesProvider);
        ref.invalidate(homeServicesProvider);
        messenger.showSnackBar(
          const SnackBar(content: Text('Service deleted.')),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final status = (service.approvalStatus ?? 'PENDING').toUpperCase();
    final statusInfo = !service.active
        ? ('Inactive', palette.muted)
        : switch (status) {
            'APPROVED' => ('Approved', palette.verified),
            'REJECTED' => ('Rejected', palette.error),
            _ => ('Pending review', palette.star),
          };
    final (label, color) = statusInfo;

    final reason = service.rejectionReason?.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: palette.placeholder,
                backgroundImage:
                    (service.photoUrl != null && service.photoUrl!.isNotEmpty)
                        ? NetworkImage(resolveMediaUrl(service.photoUrl!))
                        : null,
                child: (service.photoUrl == null || service.photoUrl!.isEmpty)
                    ? Icon(Icons.handyman_outlined, color: palette.muted)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name, style: t.titleMedium),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        service.categoryName,
                        if (service.city != null && service.city!.isNotEmpty)
                          service.city!,
                        if (service.serviceCharge != null)
                          formatRs(service.serviceCharge!),
                      ].join(' · '),
                      style: t.bodySmall?.copyWith(color: palette.muted),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 44,
                height: 44,
                child: PopupMenuButton<String>(
                  tooltip: 'More options',
                  enabled: !_busy,
                  icon: _busy
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.muted,
                          ),
                        )
                      : Icon(Icons.more_horiz_rounded, color: palette.ink),
                  onSelected: (value) {
                    if (value == 'edit') widget.onEdit();
                    if (value == 'toggle') _toggleActive();
                    if (value == 'delete') _delete();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(
                        status == 'REJECTED'
                            ? 'Edit & resubmit'
                            : 'Edit service',
                      ),
                    ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(
                        service.active ? 'Mark inactive' : 'Mark active',
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete service',
                        style: TextStyle(color: palette.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (service.servicesOffered != null &&
              service.servicesOffered!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              service.servicesOffered!.trim(),
              style: t.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Phone: ${service.phoneNumber}',
            style: t.bodySmall?.copyWith(color: palette.muted),
          ),
          if (!service.active) ...[
            const SizedBox(height: 6),
            Text(
              'Hidden from public search.',
              style: t.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
          if (status == 'PENDING') ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.star.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Waiting for admin approval before appearing publicly.',
                style: t.bodySmall?.copyWith(color: palette.star),
              ),
            ),
          ],
          if (status == 'REJECTED') ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.error.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: palette.error.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rejection reason',
                    style: t.labelMedium?.copyWith(
                      color: palette.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (reason != null && reason.isNotEmpty)
                        ? reason
                        : 'No specific reason provided by admin.',
                    style: t.bodySmall?.copyWith(color: palette.error),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
