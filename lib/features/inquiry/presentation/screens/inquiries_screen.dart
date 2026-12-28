import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/inquiry/domain/entities/inquiry.dart';
import 'package:hamrospace/features/inquiry/presentation/providers/inquiry_providers.dart';

class InquiriesScreen extends ConsumerStatefulWidget {
  const InquiriesScreen({super.key});

  @override
  ConsumerState<InquiriesScreen> createState() => _InquiriesScreenState();
}

class _InquiriesScreenState extends ConsumerState<InquiriesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        title: const Text('Inquiries'),
        backgroundColor: p.canvas,
        bottom: TabBar(
          controller: _tab,
          tabs: const [Tab(text: 'Sent'), Tab(text: 'Received')],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _InquiryList(kind: _InquiryKind.sent),
          _InquiryList(kind: _InquiryKind.received),
        ],
      ),
    );
  }
}

enum _InquiryKind { sent, received }

class _InquiryList extends ConsumerWidget {
  const _InquiryList({required this.kind});
  final _InquiryKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = kind == _InquiryKind.sent
        ? ref.watch(myInquiriesProvider)
        : ref.watch(hostInquiryRequestsProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        failure: e is Failure ? e : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(kind == _InquiryKind.sent ? myInquiriesProvider : hostInquiryRequestsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return EmptyView(
            icon: Icons.mail_outline_rounded,
            title: kind == _InquiryKind.sent ? 'No inquiries sent' : 'No inquiry requests',
            message: kind == _InquiryKind.sent
                ? 'When you ask about an inquiry-mode listing, it will appear here.'
                : 'Visit/inquiry requests for your listings will appear here.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myInquiriesProvider);
            ref.invalidate(hostInquiryRequestsProvider);
            await Future<void>.delayed(const Duration(milliseconds: 200));
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _InquiryCard(inquiry: items[i], kind: kind),
          ),
        );
      },
    );
  }
}

class _InquiryCard extends ConsumerWidget {
  const _InquiryCard({required this.inquiry, required this.kind});
  final Inquiry inquiry;
  final _InquiryKind kind;

  Color _statusColor(BuildContext context, InquiryStatus s) {
    final p = context.palette;
    return switch (s) {
      InquiryStatus.pending => Colors.orange,
      InquiryStatus.accepted => p.verified,
      InquiryStatus.rejected => Colors.red,
      InquiryStatus.cancelled => p.muted,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final inq = inquiry;
    final canAccept = kind == _InquiryKind.received && inq.status == InquiryStatus.pending;
    final canReject = kind == _InquiryKind.received && inq.status == InquiryStatus.pending;
    final canCancel = kind == _InquiryKind.sent && inq.status == InquiryStatus.pending;

    Future<void> act(Future<dynamic> Function() fn, String okMsg) async {
      final res = await fn();
      res.fold(
        (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.displayMessage))),
        (_) {
          refreshInquiries(ref);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(okMsg)));
        },
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(inq.listingTitle.isEmpty ? 'Listing' : inq.listingTitle, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: p.ink))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _statusColor(context, inq.status).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(inq.status.name, style: t.labelSmall?.copyWith(color: _statusColor(context, inq.status), fontWeight: FontWeight.w700)),
          ),
        ]),
        if ((inq.message ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(inq.message!, style: t.bodyMedium?.copyWith(color: p.muted)),
        ],
        if ((inq.hostNote ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Host note: ${inq.hostNote}', style: t.bodySmall?.copyWith(color: p.muted)),
        ],
        if (inq.status == InquiryStatus.accepted) ...[
          const SizedBox(height: 8),
          Text('Accepted. Contact/location can now be shared by the listing.', style: t.bodySmall?.copyWith(color: p.verified)),
        ],
        const SizedBox(height: 10),
        Row(children: [
          if (canAccept)
            TextButton(
              onPressed: () => act(() => ref.read(decideInquiryProvider).accept(inq.id), 'Inquiry accepted'),
              child: const Text('Accept'),
            ),
          if (canReject)
            TextButton(
              onPressed: () => act(() => ref.read(decideInquiryProvider).reject(inq.id), 'Inquiry rejected'),
              child: const Text('Reject'),
            ),
          if (canCancel)
            TextButton(
              onPressed: () => act(() => ref.read(cancelInquiryProvider)(inq.id), 'Inquiry cancelled'),
              child: const Text('Cancel'),
            ),
        ]),
      ]),
    );
  }
}
