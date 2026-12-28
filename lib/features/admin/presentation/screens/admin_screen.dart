import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/admin/data/models/admin_models.dart';
import 'package:hamrospace/features/admin/presentation/providers/admin_providers.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});
  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 8, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(adminUsersProvider);
    ref.invalidate(adminListingsProvider);
    ref.invalidate(adminReviewsProvider);
    ref.invalidate(adminRefundRequestsProvider);
    ref.invalidate(adminAmenitiesProvider);
    ref.invalidate(adminBroadcastsProvider);
    ref.invalidate(adminReportedListingsProvider);
    ref.invalidate(adminListingReportsProvider(null));
    ref.invalidate(adminAppReportSummariesProvider);
    ref.invalidate(adminAppReportsProvider(null));
    ref.invalidate(adminHomeServicesProvider);
    ref.invalidate(adminServiceCategoriesProvider);
  }

  void _showAddMenu() {
    final p = context.palette;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: Icon(Icons.campaign_outlined, color: p.ink),
            title: const Text('Send promotional notification'),
            subtitle: const Text('Broadcast or schedule an alert to users'),
            onTap: () {
              Navigator.pop(ctx);
              _tabs.animateTo(6);
            },
          ),
          ListTile(
            leading: Icon(Icons.playlist_add_outlined, color: p.ink),
            title: const Text('Add amenity'),
            subtitle: const Text('Create a new listing amenity'),
            onTap: () {
              Navigator.pop(ctx);
              _tabs.animateTo(5);
              _showAmenityDialog(context, ref);
            },
          ),
          ListTile(
            leading: Icon(Icons.category_outlined, color: p.ink),
            title: const Text('Add service category'),
            subtitle: const Text('Create a home-service category/type'),
            onTap: () {
              Navigator.pop(ctx);
              context.push(AppRoutes.adminHomeServices);
            },
          ),
          ListTile(
            leading: Icon(Icons.handyman_outlined, color: p.ink),
            title: const Text('Add service provider'),
            subtitle: const Text('Add a provider with map location & details'),
            onTap: () {
              Navigator.pop(ctx);
              context.push(AppRoutes.adminHomeServices);
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final role = ref.watch(authControllerProvider.select((s) => s.user?.role));
    if (role != UserRole.admin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Panel')),
        body: const EmptyView(
          icon: Icons.lock_outline_rounded,
          title: 'Admin access required',
          message: 'Sign in with an admin account to manage HamroSpace.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshAll,
          ),
          IconButton(
            tooltip: 'Home services',
            icon: const Icon(Icons.handyman_outlined),
            onPressed: () => context.push(AppRoutes.adminHomeServices),
          ),
          IconButton(
            tooltip: 'Listing types',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push(AppRoutes.adminListingTypes),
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
                  Tab(text: 'Dashboard'),
                  Tab(text: 'Users'),
                  Tab(text: 'Listings'),
                  Tab(text: 'Reviews'),
                  Tab(text: 'Refunds'),
                  Tab(text: 'Amenities'),
                  Tab(text: 'Broadcast'),
                  Tab(text: 'Reports'),
                ],
              ),
              Divider(height: 1, color: p.line),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.ink,
        foregroundColor: p.canvas,
        onPressed: _showAddMenu,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _DashboardTab(onGo: (i) => _tabs.animateTo(i), onRefresh: _refreshAll),
          const _UsersTab(),
          const _ListingsTab(),
          const _ReviewsTab(),
          const _RefundsTab(),
          const _AmenitiesTab(),
          const _BroadcastTab(),
          const _ReportsTab(),
        ],
      ),
    );
  }
}

class _AdminSurface extends StatelessWidget {
  const _AdminSurface({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({required this.onGo, required this.onRefresh});
  final void Function(int index) onGo;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final users = ref.watch(adminUsersProvider);
    final listings = ref.watch(adminListingsProvider);
    final reviews = ref.watch(adminReviewsProvider);
    final refunds = ref.watch(adminRefundRequestsProvider);
    final amenities = ref.watch(adminAmenitiesProvider);
    final reportedListings = ref.watch(adminReportedListingsProvider);
    final services = ref.watch(adminHomeServicesProvider);

    int? count(AsyncValue<List<dynamic>> a) => a.valueOrNull?.length;
    int countWhere<T>(AsyncValue<List<T>> a, bool Function(T) test) =>
        a.valueOrNull?.where(test).length ?? 0;

    final totalUsers = count(users);
    final totalListings = count(listings);
    final pendingListings = countWhere(
        listings, (l) => l.status.toUpperCase() == 'PENDING' || !l.verified);
    final totalReviews = count(reviews);
    final hiddenReviews = countWhere(reviews, (r) => r.hidden);
    final totalRefunds = count(refunds);
    final totalAmenities = count(amenities);
    final totalReported = count(reportedListings);
    final openReports = reportedListings.valueOrNull
            ?.fold<int>(0, (sum, r) => sum + r.openReportCount) ??
        0;
    final totalServices = count(services);
    final pendingServices = countWhere(
        services, (s) => (s.approvalStatus ?? '').toUpperCase() == 'PENDING');

    Widget stat(
      String title,
      String value,
      IconData icon, {
      required Color iconBg,
      required Color iconFg,
      VoidCallback? onTap,
      String? subtitle,
    }) {
      return _AdminSurface(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconFg),
            ),
            const Spacer(),
            Text(
              value,
              style: t.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: p.ink,
              ),
            ),
          ]),
          const Spacer(),
          Text(title, style: t.titleSmall),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: t.bodySmall?.copyWith(color: p.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ]),
      );
    }

    Widget sectionTitle(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
          child: Text(text, style: t.titleMedium),
        );

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Text('Overview', style: t.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'Platform moderation, users, refunds & alerts.',
            style: t.bodyMedium?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              stat(
                'Users',
                totalUsers?.toString() ?? '—',
                Icons.people_outline_rounded,
                iconBg: p.surfaceAlt,
                iconFg: p.ink,
                onTap: () => onGo(1),
                subtitle: 'Total registered',
              ),
              stat(
                'Listings',
                totalListings?.toString() ?? '—',
                Icons.home_work_outlined,
                iconBg: p.verifiedBg,
                iconFg: p.verified,
                onTap: () => onGo(2),
                subtitle: '$pendingListings need attention',
              ),
              stat(
                'Reviews',
                totalReviews?.toString() ?? '—',
                Icons.rate_review_outlined,
                iconBg: p.surfaceAlt,
                iconFg: p.ink,
                onTap: () => onGo(3),
                subtitle: '$hiddenReviews hidden',
              ),
              stat(
                'Refunds',
                totalRefunds?.toString() ?? '—',
                Icons.currency_exchange_rounded,
                iconBg: p.primarySoft,
                iconFg: p.primarySoftText,
                onTap: () => onGo(4),
                subtitle: 'Pending refunds',
              ),
              stat(
                'Amenities',
                totalAmenities?.toString() ?? '—',
                Icons.checklist_rounded,
                iconBg: p.surfaceAlt,
                iconFg: p.ink,
                onTap: () => onGo(5),
                subtitle: 'Catalog items',
              ),
              stat(
                'Reports',
                totalReported?.toString() ?? '—',
                Icons.flag_outlined,
                iconBg: p.primarySoft,
                iconFg: p.primarySoftText,
                onTap: () => onGo(7),
                subtitle: '$openReports open report(s)',
              ),
              stat(
                'Home Services',
                totalServices?.toString() ?? '—',
                Icons.handyman_outlined,
                iconBg: p.surfaceAlt,
                iconFg: p.ink,
                onTap: () => context.push(AppRoutes.adminHomeServices),
                subtitle: '$pendingServices pending approval',
              ),
            ],
          ),
          const SizedBox(height: 20),
          sectionTitle('Quick actions'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FilledButton.icon(
              onPressed: () => onGo(6),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.campaign_outlined, size: 18),
              label: const Text('Send broadcast'),
            ),
            OutlinedButton.icon(
              onPressed: () => onGo(5),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.playlist_add_outlined, size: 18),
              label: const Text('Manage amenities'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.adminHomeServices),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.handyman_outlined, size: 18),
              label: const Text('Home services'),
            ),
            OutlinedButton.icon(
              onPressed: onRefresh,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
            ),
          ]),
          const SizedBox(height: 20),
          sectionTitle('Needs attention'),
          _AdminSurface(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(
                leading: Icon(Icons.verified_outlined, color: p.ink),
                title: const Text('Listings needing verification/approval'),
                subtitle: Text('$pendingListings listing(s)'),
                trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                onTap: () => onGo(2),
              ),
              Divider(height: 1, color: p.line),
              ListTile(
                leading: Icon(Icons.currency_exchange_rounded, color: p.ink),
                title: const Text('Pending booking refunds'),
                subtitle: Text('${totalRefunds ?? 0} refund(s)'),
                trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                onTap: () => onGo(4),
              ),
              Divider(height: 1, color: p.line),
              ListTile(
                leading: Icon(Icons.handyman_outlined, color: p.ink),
                title: const Text('Home service submissions pending approval'),
                subtitle: Text('$pendingServices submission(s)'),
                trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                onTap: () => context.push(AppRoutes.adminHomeServices),
              ),
              Divider(height: 1, color: p.line),
              ListTile(
                leading: Icon(Icons.visibility_off_outlined, color: p.ink),
                title: const Text('Hidden reviews'),
                subtitle: Text('$hiddenReviews review(s) hidden'),
                trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                onTap: () => onGo(3),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

// ── Users Tab ───────────────────────────────────────────────────────────────

class _UsersTab extends ConsumerStatefulWidget {
  const _UsersTab();
  @override
  ConsumerState<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<_UsersTab> {
  String _q = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminUsersProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(adminUsersProvider),
      ),
      data: (items) {
        final q = _q.trim().toLowerCase();
        final filtered = items.where((u) {
          final matchesQ = q.isEmpty ||
              u.fullName.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              u.role.toLowerCase().contains(q) ||
              u.status.toLowerCase().contains(q);
          final matchesF = switch (_filter) {
            'Admins' => u.role.toUpperCase() == 'ADMIN',
            'Suspended' => u.status.toUpperCase() == 'SUSPENDED',
            'Blocked' => u.status.toUpperCase() == 'BLOCKED',
            'Unverified' => !u.emailVerified,
            _ => true,
          };
          return matchesQ && matchesF;
        }).toList();
        return Column(children: [
          _SearchBar(
            hint: 'Search users by name, email, role...',
            onChanged: (v) => setState(() => _q = v),
          ),
          _FilterChipsRow(
            options: const ['All', 'Admins', 'Suspended', 'Blocked', 'Unverified'],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyView(
                    icon: Icons.people_outline_rounded,
                    title: 'No users found',
                  )
                : RefreshIndicator(
                    onRefresh: () async => ref.invalidate(adminUsersProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _UserCard(user: filtered[i]),
                    ),
                  ),
          ),
        ]);
      },
    );
  }
}

class _UserCard extends ConsumerWidget {
  const _UserCard({required this.user});
  final AdminUser user;

  Future<void> _changeStatus(
      BuildContext context, WidgetRef ref, String status) async {
    String? reason;
    if (status == 'SUSPENDED' || status == 'BLOCKED') {
      reason = await _askReason(
        context,
        title: status == 'BLOCKED' ? 'Block user' : 'Suspend user',
        hint: 'Reason (optional)',
        confirmLabel: status == 'BLOCKED' ? 'Block' : 'Suspend',
      );
      if (reason == null) return;
    }
    final r = await guard(
      () => ref
          .read(adminRemoteProvider)
          .updateUserStatus(user.id, status, reason: reason),
    );
    if (!context.mounted) return;
    r.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        ref.invalidate(adminUsersProvider);
        _snack(context, 'User status updated to $status');
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final upperStatus = user.status.toUpperCase();
    final initial = (user.fullName.isNotEmpty ? user.fullName : user.email)
        .characters
        .first
        .toUpperCase();
    return _AdminSurface(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            backgroundColor: p.surfaceAlt,
            foregroundColor: p.ink,
            child: Text(initial, style: t.titleSmall),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName.isEmpty ? user.email : user.fullName,
                  style: t.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(user.email, style: t.bodySmall?.copyWith(color: p.muted)),
              ],
            ),
          ),
          _chip(context, user.role),
          const SizedBox(width: 6),
          _chip(context, user.status),
        ]),
        if ((user.blockedReason ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Reason: ${user.blockedReason}',
            style: t.bodySmall?.copyWith(color: p.error),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PopupMenuButton<String>(
            onSelected: (s) => _changeStatus(context, ref, s),
            itemBuilder: (_) => [
              if (upperStatus != 'ACTIVE')
                const PopupMenuItem(value: 'ACTIVE', child: Text('Activate')),
              if (upperStatus != 'SUSPENDED')
                const PopupMenuItem(
                    value: 'SUSPENDED', child: Text('Suspend')),
              if (upperStatus != 'BLOCKED')
                const PopupMenuItem(value: 'BLOCKED', child: Text('Block')),
            ],
            child: IgnorePointer(
              child: OutlinedButton.icon(
                onPressed: () {},
                style: _compactOutlined(context),
                icon: const Icon(Icons.manage_accounts_outlined, size: 17),
                label: const Text('Status'),
              ),
            ),
          ),
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final next = user.role == 'ADMIN' ? 'USER' : 'ADMIN';
              final r = await guard(() =>
                  ref.read(adminRemoteProvider).updateUserRole(user.id, next));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminUsersProvider);
                _snack(context, 'Role updated to $next');
              });
            },
            child: Text(user.role == 'ADMIN' ? 'Make User' : 'Make Admin'),
          ),
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final r = await guard(() => ref
                  .read(adminRemoteProvider)
                  .updateUserVerification(user.id, !user.emailVerified));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminUsersProvider);
                _snack(context, 'Verification updated');
              });
            },
            child: Text(user.emailVerified ? 'Unverify email' : 'Verify email'),
          ),
          OutlinedButton.icon(
            style: _compactOutlined(context),
            onPressed: () async {
              final ok = await _confirmDialog(
                context,
                title: 'Send password reset?',
                message: 'Send a password reset email to ${user.email}?',
                confirmLabel: 'Send email',
              );
              if (ok != true) return;
              final r = await guard(() =>
                  ref.read(adminRemoteProvider).sendUserPasswordReset(user.id));
              if (!context.mounted) return;
              r.fold(
                (f) => _snack(context, f.displayMessage),
                (_) => _snack(context, 'Password reset email sent'),
              );
            },
            icon: const Icon(Icons.lock_reset_rounded, size: 17),
            label: const Text('Reset password'),
          ),
        ]),
      ]),
    );
  }
}

// ── Listings Tab (My-listings-style cards + search) ─────────────────────────

class _ListingsTab extends ConsumerStatefulWidget {
  const _ListingsTab();
  @override
  ConsumerState<_ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends ConsumerState<_ListingsTab> {
  String _q = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final async = ref.watch(adminListingsProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(adminListingsProvider),
      ),
      data: (items) {
        final q = _q.trim().toLowerCase();
        final filtered = items.where((l) {
          final matchesQ = q.isEmpty ||
              l.title.toLowerCase().contains(q) ||
              l.address.toLowerCase().contains(q) ||
              (l.area ?? '').toLowerCase().contains(q) ||
              l.status.toLowerCase().contains(q) ||
              l.propertyType.label.toLowerCase().contains(q);
          final upper = l.status.toUpperCase();
          final matchesF = switch (_filter) {
            'Pending' => upper == 'PENDING',
            'Active' => upper == 'ACTIVE',
            'Rented' => upper == 'RENTED',
            'Rejected' => upper == 'REJECTED',
            'Unverified' => !l.verified,
            _ => true,
          };
          return matchesQ && matchesF;
        }).toList();
        return Column(children: [
          _SearchBar(
            hint: 'Search listings by title, address, status...',
            onChanged: (v) => setState(() => _q = v),
          ),
          _FilterChipsRow(
            options: const [
              'All',
              'Pending',
              'Active',
              'Rented',
              'Rejected',
              'Unverified',
            ],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${filtered.length} ${filtered.length == 1 ? 'listing' : 'listings'}',
                style: t.bodySmall?.copyWith(color: p.muted),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyView(
                    icon: Icons.home_work_outlined,
                    title: 'No listings found',
                  )
                : RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(adminListingsProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _ListingCard(listing: filtered[i]),
                    ),
                  ),
          ),
        ]);
      },
    );
  }
}

class _ListingCard extends ConsumerWidget {
  const _ListingCard({required this.listing});
  final AdminListing listing;

  Future<void> _changeStatus(
      BuildContext context, WidgetRef ref, String status) async {
    String? reason;
    if (status == 'REJECTED') {
      reason = await _askReason(
        context,
        title: 'Reject listing',
        hint: 'Rejection reason (optional)',
        confirmLabel: 'Reject',
      );
      if (reason == null) return;
    }
    final r = await guard(
      () => ref
          .read(adminRemoteProvider)
          .updateListingStatus(listing.id, status, reason: reason),
    );
    if (!context.mounted) return;
    r.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        ref.invalidate(adminListingsProvider);
        _snack(context, 'Listing status updated to $status');
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final upper = listing.status.toUpperCase();
    final imageUrl = listing.coverImageUrl == null
        ? null
        : resolveMediaUrl(listing.coverImageUrl!);
    final area = (listing.area != null && listing.area!.trim().isNotEmpty)
        ? listing.area!.trim()
        : listing.address;

    return _AdminSurface(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(AppRoutes.listing(listing.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 92,
                  height: 92,
                  child: imageUrl == null
                      ? Container(
                          color: p.surfaceAlt,
                          alignment: Alignment.center,
                          child: Icon(Icons.image_outlined, color: p.muted),
                        )
                      : CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: p.surfaceAlt),
                          errorWidget: (_, __, ___) => Container(
                            color: p.surfaceAlt,
                            alignment: Alignment.center,
                            child: Icon(Icons.image_outlined, color: p.muted),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title,
                      style: t.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      area,
                      style: t.bodySmall?.copyWith(color: p.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${listing.propertyType.label} · ${listing.roomType.label}',
                      style: t.bodySmall?.copyWith(color: p.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${formatRs(listing.rent)} ${listing.pricingType.unit}',
                      style: t.titleSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _chip(context, listing.status),
            _chip(context, listing.verified ? 'VERIFIED' : 'UNVERIFIED'),
            _chip(context, listing.active ? 'ACTIVE' : 'INACTIVE'),
          ]),
          if ((listing.rejectionReason ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Rejection reason: ${listing.rejectionReason}',
              style: t.bodySmall?.copyWith(color: p.error),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(
              style: _compactOutlined(context),
              onPressed: () async {
                final r = await guard(() => ref
                    .read(adminRemoteProvider)
                    .updateListingVerified(listing.id, !listing.verified));
                if (!context.mounted) return;
                r.fold((f) => _snack(context, f.displayMessage), (_) {
                  ref.invalidate(adminListingsProvider);
                  _snack(context, 'Listing updated');
                });
              },
              child: Text(listing.verified ? 'Unverify' : 'Verify'),
            ),
            OutlinedButton(
              style: _compactOutlined(context),
              onPressed: () async {
                final r = await guard(() => ref
                    .read(adminRemoteProvider)
                    .updateListingActive(listing.id, !listing.active));
                if (!context.mounted) return;
                r.fold((f) => _snack(context, f.displayMessage), (_) {
                  ref.invalidate(adminListingsProvider);
                  _snack(context, 'Listing updated');
                });
              },
              child: Text(listing.active ? 'Deactivate' : 'Activate'),
            ),
            PopupMenuButton<String>(
              onSelected: (s) => _changeStatus(context, ref, s),
              itemBuilder: (_) => [
                if (upper != 'ACTIVE')
                  const PopupMenuItem(
                      value: 'ACTIVE', child: Text('Approve (ACTIVE)')),
                if (upper != 'REJECTED')
                  const PopupMenuItem(
                      value: 'REJECTED', child: Text('Reject (REJECTED)')),
                if (upper != 'RENTED')
                  const PopupMenuItem(
                      value: 'RENTED', child: Text('Mark Rented')),
                if (upper != 'PENDING')
                  const PopupMenuItem(
                      value: 'PENDING', child: Text('Set Pending')),
              ],
              child: IgnorePointer(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  style: _compactOutlined(context),
                  icon: const Icon(Icons.rule_rounded, size: 17),
                  label: const Text('Moderate'),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ── Reviews Tab ─────────────────────────────────────────────────────────────

class _ReviewsTab extends ConsumerStatefulWidget {
  const _ReviewsTab();
  @override
  ConsumerState<_ReviewsTab> createState() => _ReviewsTabState();
}

class _ReviewsTabState extends ConsumerState<_ReviewsTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminReviewsProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(adminReviewsProvider),
      ),
      data: (items) {
        final q = _q.trim().toLowerCase();
        final filtered = q.isEmpty
            ? items
            : items
                .where((r) =>
                    (r.reviewerName ?? '').toLowerCase().contains(q) ||
                    r.comment.toLowerCase().contains(q) ||
                    r.rating.toString().contains(q))
                .toList();
        return Column(children: [
          _SearchBar(
            hint: 'Search reviews by name, comment...',
            onChanged: (v) => setState(() => _q = v),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyView(
                    icon: Icons.rate_review_outlined,
                    title: 'No reviews found',
                  )
                : RefreshIndicator(
                    onRefresh: () async => ref.invalidate(adminReviewsProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _ReviewCard(review: filtered[i]),
                    ),
                  ),
          ),
        ]);
      },
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.review});
  final AdminReview review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return _AdminSurface(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(review.reviewerName ?? 'Reviewer', style: t.titleSmall),
          ),
          _chip(context, review.hidden ? 'HIDDEN' : 'VISIBLE'),
        ]),
        const SizedBox(height: 4),
        Text('Rating: ${review.rating}/5',
            style: t.bodySmall?.copyWith(color: p.muted)),
        if (review.comment.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(review.comment, style: t.bodyMedium),
        ],
        if (review.imageUrls.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: review.imageUrls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  resolveMediaUrl(review.imageUrls[i]),
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 64,
                    height: 64,
                    color: p.surfaceAlt,
                    child: Icon(Icons.broken_image_outlined, size: 18, color: p.muted),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final api = ref.read(adminRemoteProvider);
              final r = await guard(() => review.hidden
                  ? api.unhideReview(review.id)
                  : api.hideReview(review.id));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminReviewsProvider);
                _snack(context, 'Review updated');
              });
            },
            child: Text(review.hidden ? 'Unhide' : 'Hide'),
          ),
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final ok = await _confirmDialog(
                context,
                title: 'Delete review?',
                message: 'This permanently removes the review.',
                confirmLabel: 'Delete',
                destructive: true,
              );
              if (ok != true) return;
              final r = await guard(
                  () => ref.read(adminRemoteProvider).deleteReview(review.id));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminReviewsProvider);
                _snack(context, 'Review deleted');
              });
            },
            child: const Text('Delete'),
          ),
        ]),
      ]),
    );
  }
}

// ── Refunds & Booking Fees Tab ──────────────────────────────────────────────

class _RefundsTab extends ConsumerStatefulWidget {
  const _RefundsTab();

  @override
  ConsumerState<_RefundsTab> createState() => _RefundsTabState();
}

class _RefundsTabState extends ConsumerState<_RefundsTab> {
  bool _pendingOnly = true;

  Future<({String? reference, String? note})?> _askTransferDialog(
    BuildContext context,
    String title,
    String amountText,
  ) async {
    final refCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final res = await showDialog<({String? reference, String? note})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Amount: $amountText'),
            const SizedBox(height: 12),
            TextField(
              controller: refCtrl,
              decoration: const InputDecoration(
                labelText: 'Transaction reference (optional)',
                hintText: 'Khalti / bank txn ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              (reference: refCtrl.text.trim(), note: noteCtrl.text.trim()),
            ),
            child: const Text('Confirm transferred'),
          ),
        ],
      ),
    );
    refCtrl.dispose();
    noteCtrl.dispose();
    return res;
  }

  Future<void> _markFeePaidDialog(BuildContext context, WidgetRef ref) async {
    final c = TextEditingController();
    final id = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark booking fee paid'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(
            labelText: 'Booking ID (UUID)',
            hintText: 'Paste booking ID',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = c.text.trim();
              if (v.isEmpty) return;
              Navigator.pop(ctx, v);
            },
            child: const Text('Mark paid'),
          ),
        ],
      ),
    );
    c.dispose();
    if (id == null || !context.mounted) return;
    final r =
        await guard(() => ref.read(adminRemoteProvider).markBookingFeePaid(id));
    if (!context.mounted) return;
    r.fold(
      (f) => _snack(context, f.displayMessage),
      (_) => _snack(context, 'Booking fee marked as paid'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final async = ref.watch(adminSettlementsProvider(_pendingOnly));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Pending')),
                    ButtonSegment(value: false, label: Text('All')),
                  ],
                  selected: {_pendingOnly},
                  onSelectionChanged: (s) =>
                      setState(() => _pendingOnly = s.first),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: _compactOutlined(context),
                onPressed: () => _markFeePaidDialog(context, ref),
                icon: const Icon(Icons.payments_outlined, size: 17),
                label: const Text('Fee paid'),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(
              failure: e is Failure
                  ? e
                  : Failure(type: FailureType.unknown, message: e.toString()),
              onRetry: () => ref.invalidate(adminSettlementsProvider(_pendingOnly)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return EmptyView(
                  icon: Icons.currency_exchange_rounded,
                  title: _pendingOnly
                      ? 'No pending payouts or refunds'
                      : 'No settlements yet',
                );
              }
              return RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(adminSettlementsProvider(_pendingOnly)),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final s = items[i];
                    return _AdminSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(s.listingTitle, style: t.titleMedium),
                              ),
                              Text(
                                s.bookingStatus.label,
                                style: t.labelMedium?.copyWith(color: p.muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Paid online: ${formatRs(s.paidAmount)}${s.settlementRule != null ? ' • ${s.settlementRule}' : ''}',
                            style: t.bodySmall?.copyWith(color: p.muted),
                          ),
                          if (s.guestRefundAmount > 0 ||
                              s.guestRefundStatus != SettlementStatus.none) ...[
                            const Divider(height: 18),
                            Text(
                              'Guest refund: ${formatRs(s.guestRefundAmount)} (${s.guestRefundStatus.label})',
                              style: t.titleSmall,
                            ),
                            Text(
                              'Guest: ${s.guestName ?? 'Guest'}${s.guestPhone != null ? ' • ${s.guestPhone}' : ''}${s.guestEmail != null ? ' • ${s.guestEmail}' : ''}',
                              style: t.bodySmall?.copyWith(color: p.body),
                            ),
                            if ((s.guestRefundReference ?? '').isNotEmpty)
                              Text('Ref: ${s.guestRefundReference}',
                                  style: t.bodySmall?.copyWith(color: p.muted)),
                            if (s.guestRefundStatus == SettlementStatus.pendingAdmin)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 38),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                    ),
                                    onPressed: () async {
                                      final input = await _askTransferDialog(
                                        context,
                                        'Mark guest refund transferred',
                                        formatRs(s.guestRefundAmount),
                                      );
                                      if (input == null || !context.mounted) return;
                                      final res = await guard(() => ref
                                          .read(adminRemoteProvider)
                                          .markGuestRefundTransferred(
                                            s.bookingId,
                                            reference: input.reference,
                                            note: input.note,
                                          ));
                                      if (!context.mounted) return;
                                      res.fold(
                                        (f) => _snack(context, f.displayMessage),
                                        (_) {
                                          ref.invalidate(
                                              adminSettlementsProvider(_pendingOnly));
                                          _snack(context,
                                              'Guest refund marked as transferred');
                                        },
                                      );
                                    },
                                    child: const Text('Mark refund transferred'),
                                  ),
                                ),
                              ),
                          ],
                          if (s.hostPayoutAmount > 0 ||
                              s.hostPayoutStatus != SettlementStatus.none) ...[
                            const Divider(height: 18),
                            Text(
                              'Host payout: ${formatRs(s.hostPayoutAmount)} (${s.hostPayoutStatus.label})',
                              style: t.titleSmall,
                            ),
                            Text(
                              'Host: ${s.hostName ?? 'Host'}${s.hostPhone != null ? ' • ${s.hostPhone}' : ''}',
                              style: t.bodySmall?.copyWith(color: p.body),
                            ),
                            if ((s.hostPayoutKhaltiNumber ?? '').isNotEmpty)
                              Text(
                                'Host Khalti: ${s.hostPayoutKhaltiNumber}',
                                style: t.bodySmall?.copyWith(color: p.ink),
                              ),
                            if ((s.hostPayoutAccountDetails ?? '').isNotEmpty)
                              Text(
                                'Account: ${s.hostPayoutAccountDetails}',
                                style: t.bodySmall?.copyWith(color: p.body),
                              ),
                            if ((s.hostPayoutReference ?? '').isNotEmpty)
                              Text('Ref: ${s.hostPayoutReference}',
                                  style: t.bodySmall?.copyWith(color: p.muted)),
                            if (s.hostPayoutStatus == SettlementStatus.pendingAdmin)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 38),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                    ),
                                    onPressed: () async {
                                      final input = await _askTransferDialog(
                                        context,
                                        'Mark host payout transferred',
                                        formatRs(s.hostPayoutAmount),
                                      );
                                      if (input == null || !context.mounted) return;
                                      final res = await guard(() => ref
                                          .read(adminRemoteProvider)
                                          .markHostPayoutTransferred(
                                            s.bookingId,
                                            reference: input.reference,
                                            note: input.note,
                                          ));
                                      if (!context.mounted) return;
                                      res.fold(
                                        (f) => _snack(context, f.displayMessage),
                                        (_) {
                                          ref.invalidate(
                                              adminSettlementsProvider(_pendingOnly));
                                          _snack(context,
                                              'Host payout marked as transferred');
                                        },
                                      );
                                    },
                                    child: const Text('Mark host paid'),
                                  ),
                                ),
                              ),
                          ],
                          if ((s.settlementNote ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text('Note: ${s.settlementNote}',
                                style: t.bodySmall?.copyWith(color: p.muted)),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Amenities Tab ───────────────────────────────────────────────────────────

class _AmenitiesTab extends ConsumerStatefulWidget {
  const _AmenitiesTab();
  @override
  ConsumerState<_AmenitiesTab> createState() => _AmenitiesTabState();
}

class _AmenitiesTabState extends ConsumerState<_AmenitiesTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminAmenitiesProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(adminAmenitiesProvider),
      ),
      data: (items) {
        final q = _q.trim().toLowerCase();
        final filtered = q.isEmpty
            ? items
            : items
                .where((a) =>
                    a.name.toLowerCase().contains(q) ||
                    (a.description ?? '').toLowerCase().contains(q))
                .toList();
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Row(children: [
              Expanded(
                child: _SearchField(
                  hint: 'Search amenities...',
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () => _showAmenityDialog(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
            ]),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyView(
                    icon: Icons.checklist_rounded,
                    title: 'No amenities found',
                  )
                : RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(adminAmenitiesProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) =>
                          _AmenityCard(amenity: filtered[i]),
                    ),
                  ),
          ),
        ]);
      },
    );
  }
}

class _AmenityCard extends ConsumerWidget {
  const _AmenityCard({required this.amenity});
  final Amenity amenity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return _AdminSurface(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(amenity.name, style: t.titleSmall)),
          if (amenity.featured) ...[
            _chip(context, 'FEATURED'),
            const SizedBox(width: 6),
          ],
          _chip(context, amenity.active ? 'ACTIVE' : 'INACTIVE'),
        ]),
        if ((amenity.description ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(amenity.description!, style: t.bodySmall?.copyWith(color: p.muted)),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () =>
                _showAmenityDialog(context, ref, existing: amenity),
            child: const Text('Edit'),
          ),
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final r = await guard(() => ref
                  .read(adminRemoteProvider)
                  .toggleAmenityFeatured(amenity.id));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminAmenitiesProvider);
                _snack(context, 'Amenity updated');
              });
            },
            child: Text(amenity.featured ? 'Unfeature' : 'Feature'),
          ),
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final r = await guard(() => ref
                  .read(adminRemoteProvider)
                  .toggleAmenityActive(amenity.id));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminAmenitiesProvider);
                _snack(context, 'Amenity updated');
              });
            },
            child: Text(amenity.active ? 'Deactivate' : 'Activate'),
          ),
          OutlinedButton(
            style: _compactOutlined(context),
            onPressed: () async {
              final ok = await _confirmDialog(
                context,
                title: 'Delete amenity?',
                message: 'Delete "${amenity.name}"?',
                confirmLabel: 'Delete',
                destructive: true,
              );
              if (ok != true) return;
              final r = await guard(() =>
                  ref.read(adminRemoteProvider).deleteAmenity(amenity.id));
              if (!context.mounted) return;
              r.fold((f) => _snack(context, f.displayMessage), (_) {
                ref.invalidate(adminAmenitiesProvider);
                _snack(context, 'Amenity deleted');
              });
            },
            child: const Text('Delete'),
          ),
        ]),
      ]),
    );
  }
}

Future<void> _showAmenityDialog(
  BuildContext context,
  WidgetRef ref, {
  Amenity? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  final iconCtrl = TextEditingController(text: existing?.iconUrl ?? '');
  var featured = existing?.featured ?? false;
  var active = existing?.active ?? true;

  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(existing == null ? 'Add amenity' : 'Edit amenity'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: iconCtrl,
              decoration: const InputDecoration(labelText: 'Icon URL'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Featured'),
              value: featured,
              onChanged: (v) => setState(() => featured = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: active,
              onChanged: (v) => setState(() => active = v),
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );

  final name = nameCtrl.text.trim();
  final desc = descCtrl.text.trim();
  final icon = iconCtrl.text.trim();
  nameCtrl.dispose();
  descCtrl.dispose();
  iconCtrl.dispose();

  if (saved != true || !context.mounted) return;
  final api = ref.read(adminRemoteProvider);
  final r = await guard(() => existing == null
      ? api.createAmenity(
          name: name,
          description: desc,
          iconUrl: icon,
          featured: featured,
          active: active,
        )
      : api.updateAmenity(
          existing.id,
          name: name,
          description: desc,
          iconUrl: icon,
          featured: featured,
          active: active,
        ));
  if (!context.mounted) return;
  r.fold(
    (f) => _snack(context, f.displayMessage),
    (_) {
      ref.invalidate(adminAmenitiesProvider);
      _snack(context, existing == null ? 'Amenity created' : 'Amenity updated');
    },
  );
}

// ── Broadcast Notifications Tab ─────────────────────────────────────────────

class _BroadcastTab extends ConsumerStatefulWidget {
  const _BroadcastTab();
  @override
  ConsumerState<_BroadcastTab> createState() => _BroadcastTabState();
}

enum _RepeatPlan { once, dailyWeek, weeklyMonth }

class _BroadcastTemplate {
  const _BroadcastTemplate({
    required this.id,
    required this.label,
    required this.title,
    required this.message,
    required this.type,
    this.repeat = _RepeatPlan.once,
    this.custom = false,
  });

  final String id;
  final String label;
  final String title;
  final String message;
  final String type;
  final _RepeatPlan repeat;
  final bool custom;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'title': title,
        'message': message,
        'type': type,
        'repeat': repeat.name,
      };

  factory _BroadcastTemplate.fromJson(Map<String, dynamic> j) =>
      _BroadcastTemplate(
        id: j['id']?.toString() ?? '',
        label: j['label'] as String? ?? 'Template',
        title: j['title'] as String? ?? '',
        message: j['message'] as String? ?? '',
        type: j['type'] as String? ?? 'ANNOUNCEMENT',
        repeat: _RepeatPlan.values.firstWhere(
          (e) => e.name == j['repeat'],
          orElse: () => _RepeatPlan.once,
        ),
        custom: true,
      );
}

const _kTemplatesKey = 'admin_broadcast_templates_v1';

const _kBuiltInTemplates = <_BroadcastTemplate>[
  _BroadcastTemplate(
    id: 'builtin-new-listings',
    label: 'New verified rooms',
    title: 'New verified rooms & flats added',
    message:
        'Check out the newest verified rooms, flats, and apartments added near you on HamroSpace.',
    type: 'ANNOUNCEMENT',
    repeat: _RepeatPlan.weeklyMonth,
  ),
  _BroadcastTemplate(
    id: 'builtin-weekend-promo',
    label: 'Weekend deals',
    title: 'Weekend housing picks',
    message:
        'Explore top-rated rooms and flats with transparent pricing and direct owner contact.',
    type: 'PROMOTION',
    repeat: _RepeatPlan.weeklyMonth,
  ),
  _BroadcastTemplate(
    id: 'builtin-host-reminder',
    label: 'Host reminder',
    title: 'Keep your listing availability updated',
    message:
        'Hosts: please keep your availability and monthly rent up to date so guests can book faster.',
    type: 'ANNOUNCEMENT',
    repeat: _RepeatPlan.dailyWeek,
  ),
  _BroadcastTemplate(
    id: 'builtin-app-update',
    label: 'App update',
    title: 'HamroSpace improvements',
    message:
        'We have rolled out new speed and booking improvements to make finding your next space easier.',
    type: 'ANNOUNCEMENT',
  ),
];

class _BroadcastTabState extends ConsumerState<_BroadcastTab> {
  final _title = TextEditingController();
  final _message = TextEditingController();
  AdminUser? _recipientUser;
  String _type = 'ANNOUNCEMENT';
  String _audience = 'ALL_USERS';
  DateTime? _scheduledAt;
  _RepeatPlan _repeat = _RepeatPlan.once;
  bool _sending = false;
  int _subTab = 0; // 0 = Compose, 1 = Scheduled & Ongoing
  String _broadcastFilter = 'All';
  List<_BroadcastTemplate> _customTemplates = const [];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  void _loadTemplates() {
    try {
      final raw = ref.read(sharedPreferencesProvider).getString(_kTemplatesKey);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(_BroadcastTemplate.fromJson)
          .toList();
      _customTemplates = list;
    } catch (_) {}
  }

  Future<void> _persistTemplates(List<_BroadcastTemplate> next) async {
    setState(() => _customTemplates = next);
    try {
      await ref.read(sharedPreferencesProvider).setString(
            _kTemplatesKey,
            jsonEncode([for (final t in next) t.toJson()]),
          );
    } catch (_) {}
  }

  void _applyTemplate(_BroadcastTemplate tpl) {
    setState(() {
      _type = tpl.type;
      _repeat = tpl.repeat;
      _title.text = tpl.title;
      _message.text = tpl.message;
    });
  }

  Future<void> _saveCurrentAsTemplate() async {
    final title = _title.text.trim();
    final message = _message.text.trim();
    if (title.isEmpty || message.isEmpty) {
      _snack(context, 'Enter a title and message first to save a template.');
      return;
    }
    final label = await _askReason(
      context,
      title: 'Save broadcast template',
      hint: 'Short template name (e.g. Friday promo)',
      confirmLabel: 'Save',
    );
    if (label == null || label.isEmpty) return;
    final tpl = _BroadcastTemplate(
      id: 'tpl-${DateTime.now().millisecondsSinceEpoch}',
      label: label,
      title: title,
      message: message,
      type: _type,
      repeat: _repeat,
      custom: true,
    );
    await _persistTemplates([tpl, ..._customTemplates]);
    if (mounted) _snack(context, 'Template "$label" saved.');
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _pickRecipient() async {
    final picked = await showModalBottomSheet<AdminUser>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _RecipientPickerSheet(),
    );
    if (picked != null && mounted) {
      setState(() => _recipientUser = picked);
    }
  }

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt ?? now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _scheduledAt =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  String get _recurrenceApi => switch (_repeat) {
        _RepeatPlan.once => 'NONE',
        _RepeatPlan.dailyWeek => 'DAILY',
        _RepeatPlan.weeklyMonth => 'WEEKLY',
      };

  Future<void> _send() async {
    final title = _title.text.trim();
    final message = _message.text.trim();
    final recipient = _recipientUser?.id;
    if (title.isEmpty || message.isEmpty) {
      _snack(context, 'Title and message are required.');
      return;
    }
    if (_audience == 'SINGLE_USER' && (recipient == null || recipient.isEmpty)) {
      _snack(context, 'Pick a recipient for single user.');
      return;
    }
    setState(() => _sending = true);
    final res = await guard(
      () => ref.read(adminRemoteProvider).sendPromotionalNotification(
            title: title,
            message: message,
            type: _type,
            audience: _audience,
            recipientId: _audience == 'SINGLE_USER' ? recipient : null,
            scheduledAt: _scheduledAt,
            recurrence: _recurrenceApi,
          ),
    );

    if (!mounted) return;
    setState(() => _sending = false);
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (count) {
        final wasRepeat = _repeat != _RepeatPlan.once;
        final wasScheduled = _scheduledAt != null;
        _title.clear();
        _message.clear();
        setState(() {
          _recipientUser = null;
          _scheduledAt = null;
          _repeat = _RepeatPlan.once;
        });
        ref.invalidate(adminBroadcastsProvider);
        _snack(
          context,
          wasRepeat
              ? 'Recurring broadcast started ($count recipient(s)).'
              : (wasScheduled
                  ? 'Notification scheduled ($count recipient(s)).'
                  : 'Notification sent ($count recipient(s)).'),
        );
      },
    );
  }

  Future<void> _stopBroadcast(AdminBroadcast b) async {
    final ok = await _confirmDialog(
      context,
      title: b.isScheduled ? 'Cancel scheduled alert?' : 'Stop recurring alert?',
      message: b.isScheduled
          ? 'This will cancel "${b.title}" before it is sent.'
          : 'This will stop future ${_repeatLabel(b.recurrence).toLowerCase()} repeats of "${b.title}".',
      confirmLabel: b.isScheduled ? 'Cancel alert' : 'Stop repeat',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    final res = await guard(
      () => ref.read(adminRemoteProvider).stopBroadcast(b.broadcastId),
    );
    if (!mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        ref.invalidate(adminBroadcastsProvider);
        _snack(context, 'Broadcast stopped.');
      },
    );
  }

  String _repeatLabel(String rec) => switch (rec.toUpperCase()) {
        'DAILY' => 'Daily',
        'WEEKLY' => 'Weekly',
        _ => 'Once',
      };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final broadcastsAsync = ref.watch(adminBroadcastsProvider);
    final ongoingCount = broadcastsAsync.valueOrNull
            ?.where((b) => b.canStop)
            .length ??
        0;
    final allTemplates = [..._customTemplates, ..._kBuiltInTemplates];
    final repeatHint = switch (_repeat) {
      _RepeatPlan.once => _scheduledAt == null
          ? 'Sends once immediately.'
          : 'Scheduled once for ${formatDateTime(_scheduledAt!)}.',
      _RepeatPlan.dailyWeek => _scheduledAt == null
          ? 'Sends now and repeats every day automatically until stopped.'
          : 'Starts ${formatDateTime(_scheduledAt!)} and repeats every day until stopped.',
      _RepeatPlan.weeklyMonth => _scheduledAt == null
          ? 'Sends now and repeats every week automatically until stopped.'
          : 'Starts ${formatDateTime(_scheduledAt!)} and repeats every week until stopped.',
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: 0, label: Text('Compose')),
                ButtonSegment(
                  value: 1,
                  label: Text(
                    ongoingCount > 0
                        ? 'Scheduled ($ongoingCount)'
                        : 'Scheduled & Ongoing',
                  ),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (s) => setState(() => _subTab = s.first),
            ),
          ),
        ),
        Expanded(
          child: _subTab == 0
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Ready-made templates',
                              style: t.titleMedium),
                        ),
                        TextButton.icon(
                          onPressed: _saveCurrentAsTemplate,
                          icon: const Icon(Icons.bookmark_add_outlined,
                              size: 18),
                          label: const Text('Save template'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: allTemplates.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final tpl = allTemplates[i];
                          return InputChip(
                            label: Text(tpl.label),
                            avatar: Icon(
                              tpl.type == 'PROMOTION'
                                  ? Icons.local_offer_outlined
                                  : Icons.campaign_outlined,
                              size: 16,
                            ),
                            onPressed: () => _applyTemplate(tpl),
                            onDeleted: tpl.custom
                                ? () => _persistTemplates(
                                      _customTemplates
                                          .where((e) => e.id != tpl.id)
                                          .toList(),
                                    )
                                : null,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Compose alert', style: t.titleMedium),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _type,
                      decoration:
                          const InputDecoration(labelText: 'Notification type'),
                      items: const [
                        DropdownMenuItem(
                            value: 'ANNOUNCEMENT', child: Text('Announcement')),
                        DropdownMenuItem(
                            value: 'PROMOTION', child: Text('Promotion')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _type = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _audience,
                      decoration: const InputDecoration(labelText: 'Audience'),
                      items: const [
                        DropdownMenuItem(
                            value: 'ALL_USERS', child: Text('All users')),
                        DropdownMenuItem(
                            value: 'SINGLE_USER', child: Text('Single user')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _audience = v);
                      },
                    ),
                    if (_audience == 'SINGLE_USER') ...[
                      const SizedBox(height: 12),
                      if (_recipientUser == null)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickRecipient,
                            icon: const Icon(Icons.person_search_outlined),
                            label: const Text('Pick recipient'),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(color: p.line),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: p.surfaceAlt,
                                foregroundColor: p.ink,
                                child: Text(
                                  (_recipientUser!.fullName.isNotEmpty
                                          ? _recipientUser!.fullName
                                          : _recipientUser!.email)
                                      .characters
                                      .first
                                      .toUpperCase(),
                                  style: t.titleSmall,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _recipientUser!.fullName.isEmpty
                                          ? _recipientUser!.email
                                          : _recipientUser!.fullName,
                                      style: t.titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _recipientUser!.email,
                                      style: t.bodySmall
                                          ?.copyWith(color: p.muted),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Change recipient',
                                onPressed: _pickRecipient,
                                icon: const Icon(Icons.edit_outlined, size: 20),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Remove recipient',
                                onPressed: () =>
                                    setState(() => _recipientUser = null),
                                icon: const Icon(Icons.close_rounded, size: 20),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _title,
                      maxLength: 150,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _message,
                      maxLength: 1000,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Message'),
                    ),
                    const SizedBox(height: 10),
                    Text('Repeat plan', style: t.titleSmall),
                    const SizedBox(height: 8),
                    SegmentedButton<_RepeatPlan>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                            value: _RepeatPlan.once, label: Text('Once')),
                        ButtonSegment(
                            value: _RepeatPlan.dailyWeek, label: Text('Daily')),
                        ButtonSegment(
                            value: _RepeatPlan.weeklyMonth,
                            label: Text('Weekly')),
                      ],
                      selected: {_repeat},
                      onSelectionChanged: (s) =>
                          setState(() => _repeat = s.first),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            repeatHint,
                            style: t.bodySmall?.copyWith(color: p.muted),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickSchedule,
                          child: Text(_scheduledAt == null
                              ? 'Pick date & time'
                              : 'Change time'),
                        ),
                        if (_scheduledAt != null)
                          TextButton(
                            onPressed: () =>
                                setState(() => _scheduledAt = null),
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                      label: Text(
                        _repeat != _RepeatPlan.once
                            ? 'Schedule repeat plan'
                            : (_scheduledAt == null
                                ? 'Send now'
                                : 'Schedule alert'),
                      ),
                    ),
                  ],
                )
              : _buildBroadcastsList(context, broadcastsAsync),
        ),
      ],
    );
  }

  Widget _buildBroadcastsList(
    BuildContext context,
    AsyncValue<List<AdminBroadcast>> async,
  ) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(adminBroadcastsProvider),
      ),
      data: (items) {
        final filtered = items.where((b) {
          final st = b.status.toUpperCase();
          return switch (_broadcastFilter) {
            'Scheduled' => st == 'SCHEDULED',
            'Ongoing' => b.canStop,
            'Sent' => st == 'SENT',
            'Cancelled' => st == 'CANCELLED',
            _ => true,
          };
        }).toList();

        return Column(
          children: [
            const SizedBox(height: 6),
            _FilterChipsRow(
              options: const ['All', 'Ongoing', 'Scheduled', 'Sent', 'Cancelled'],
              selected: _broadcastFilter,
              onSelected: (v) => setState(() => _broadcastFilter = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const EmptyView(
                      icon: Icons.campaign_outlined,
                      title: 'No broadcasts found',
                    )
                  : RefreshIndicator(
                      onRefresh: () async =>
                          ref.invalidate(adminBroadcastsProvider),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final b = filtered[i];
                          final when = b.sentAt ?? b.scheduledAt ?? b.createdAt;
                          return _AdminSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(b.title, style: t.titleSmall),
                                    ),
                                    const SizedBox(width: 8),
                                    _chip(context, b.status),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(b.message, style: t.bodyMedium),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _chip(context, b.type),
                                    if (b.isRecurring)
                                      _chip(context, b.recurrence),
                                    _chip(
                                      context,
                                      '${b.recipientCount} recipient${b.recipientCount == 1 ? '' : 's'}',
                                    ),
                                  ],
                                ),
                                if (when != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    b.isScheduled
                                        ? 'Scheduled: ${formatDateTime(when)}'
                                        : 'Sent: ${formatDateTime(when)}',
                                    style:
                                        t.bodySmall?.copyWith(color: p.muted),
                                  ),
                                ],
                                if (b.canStop) ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: OutlinedButton.icon(
                                      style: _compactOutlined(context).copyWith(
                                        foregroundColor:
                                            WidgetStatePropertyAll(p.error),
                                      ),
                                      onPressed: () => _stopBroadcast(b),
                                      icon: const Icon(
                                        Icons.stop_circle_outlined,
                                        size: 17,
                                      ),
                                      label: Text(
                                        b.isScheduled
                                            ? 'Cancel scheduled'
                                            : 'Stop repeat',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _RecipientPickerSheet extends ConsumerStatefulWidget {
  const _RecipientPickerSheet();

  @override
  ConsumerState<_RecipientPickerSheet> createState() =>
      _RecipientPickerSheetState();
}

class _RecipientPickerSheetState extends ConsumerState<_RecipientPickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final async = ref.watch(adminUsersProvider);
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final available = MediaQuery.sizeOf(context).height - insets;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SizedBox(
        height: (available * 0.85).clamp(240.0, available),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pick recipient', style: t.titleLarge),
                  const SizedBox(height: 10),
                  _SearchField(
                    hint: 'Search by name, email or ID',
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: async.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(
                  failure: e is Failure
                      ? e
                      : Failure(
                          type: FailureType.unknown, message: e.toString()),
                  onRetry: () => ref.invalidate(adminUsersProvider),
                ),
                data: (users) {
                  final q = _q.trim().toLowerCase();
                  final filtered = q.isEmpty
                      ? users
                      : users
                          .where((u) =>
                              u.fullName.toLowerCase().contains(q) ||
                              u.email.toLowerCase().contains(q) ||
                              u.id.toLowerCase().contains(q))
                          .toList();
                  if (filtered.isEmpty) {
                    return const EmptyView(
                      icon: Icons.people_outline_rounded,
                      title: 'No users found',
                      message: 'Try a different name, email or ID.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final u = filtered[i];
                      final name = u.fullName.isEmpty ? u.email : u.fullName;
                      final initial = name.characters.first.toUpperCase();
                      return Material(
                        color: p.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          side: BorderSide(color: p.line),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: p.surfaceAlt,
                            foregroundColor: p.ink,
                            child: Text(initial, style: t.titleSmall),
                          ),
                          title: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            u.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: p.muted,
                          ),
                          onTap: () => Navigator.pop(context, u),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Listing Reports Tab ─────────────────────────────────────────────────────

class _ReportsTab extends ConsumerStatefulWidget {
  const _ReportsTab();
  @override
  ConsumerState<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends ConsumerState<_ReportsTab> {
  int _subTab = 0; // 0 = By listing, 1 = All reports, 2 = App issues
  String? _selectedListingId;
  String? _selectedListingTitle;
  String? _selectedAppTopic;
  String _statusFilter = 'All';
  String _sortMode = 'most'; // 'most' | 'latest'

  Future<void> _updateStatus(AdminListingReport report, String status) async {
    final res = await guard(
      () => ref
          .read(adminRemoteProvider)
          .updateListingReportStatus(report.id, status),
    );
    if (!mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        ref.invalidate(adminReportedListingsProvider);
        ref.invalidate(adminListingReportsProvider(_selectedListingId));
        ref.invalidate(adminListingReportsProvider(null));
        _snack(context, 'Report marked $status');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('By listing')),
                ButtonSegment(value: 1, label: Text('Listing reports')),
                ButtonSegment(value: 2, label: Text('App issues')),
              ],
              selected: {_subTab},
              onSelectionChanged: (s) => setState(() => _subTab = s.first),
            ),
          ),
        ),
        Expanded(
          child: switch (_subTab) {
            0 => _buildByListing(context, p, t),
            1 => _buildReportsList(context, p, t),
            _ => _buildAppIssues(context, p, t),
          },
        ),
      ],
    );
  }

  Widget _buildByListing(BuildContext context, AppPalette p, TextTheme t) {
    final async = ref.watch(adminReportedListingsProvider);
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () => ref.invalidate(adminReportedListingsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyView(
            icon: Icons.flag_outlined,
            title: 'No reported listings',
            message: 'Listings reported by users will appear here.',
          );
        }
        final sorted = [...items];
        if (_sortMode == 'latest') {
          sorted.sort((a, b) => (b.latestReportedAt ?? DateTime(2000))
              .compareTo(a.latestReportedAt ?? DateTime(2000)));
        } else {
          sorted.sort((a, b) => b.reportCount.compareTo(a.reportCount));
        }

        return Column(
          children: [
            _FilterChipsRow(
              options: const ['Most reported', 'Latest reported'],
              selected:
                  _sortMode == 'most' ? 'Most reported' : 'Latest reported',
              onSelected: (v) => setState(
                () => _sortMode = v == 'Most reported' ? 'most' : 'latest',
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(adminReportedListingsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                  itemCount: sorted.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final s = sorted[i];
                    final imageUrl = s.coverImageUrl == null
                        ? null
                        : resolveMediaUrl(s.coverImageUrl!);
                    return _AdminSurface(
                      padding: const EdgeInsets.all(12),
                      onTap: () => setState(() {
                        _selectedListingId = s.listingId;
                        _selectedListingTitle = s.listingTitle;
                        _subTab = 1;
                      }),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(
                                  width: 72,
                                  height: 72,
                                  child: imageUrl == null
                                      ? Container(
                                          color: p.surfaceAlt,
                                          alignment: Alignment.center,
                                          child: Icon(Icons.image_outlined,
                                              color: p.muted),
                                        )
                                      : CachedNetworkImage(
                                          imageUrl: imageUrl,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, __, ___) =>
                                              Container(
                                            color: p.surfaceAlt,
                                            alignment: Alignment.center,
                                            child: Icon(Icons.image_outlined,
                                                color: p.muted),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.listingTitle,
                                      style: t.titleSmall,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.listingAddress,
                                      style:
                                          t.bodySmall?.copyWith(color: p.muted),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(spacing: 6, runSpacing: 6, children: [
                                      _chip(
                                        context,
                                        '${s.reportCount} report${s.reportCount == 1 ? '' : 's'}',
                                      ),
                                      if (s.openReportCount > 0)
                                        _chip(context,
                                            '${s.openReportCount} OPEN'),
                                      _chip(context, s.listingStatus),
                                    ]),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                style: _compactOutlined(context),
                                onPressed: () => context
                                    .push(AppRoutes.listing(s.listingId)),
                                icon: const Icon(Icons.open_in_new_rounded,
                                    size: 16),
                                label: const Text('View listing'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => setState(() {
                                  _selectedListingId = s.listingId;
                                  _selectedListingTitle = s.listingTitle;
                                  _subTab = 1;
                                }),
                                icon: const Icon(Icons.list_alt_rounded,
                                    size: 16),
                                label: const Text('View reports'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReportsList(BuildContext context, AppPalette p, TextTheme t) {
    final async = ref.watch(adminListingReportsProvider(_selectedListingId));
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        failure: e is Failure
            ? e
            : Failure(type: FailureType.unknown, message: e.toString()),
        onRetry: () =>
            ref.invalidate(adminListingReportsProvider(_selectedListingId)),
      ),
      data: (items) {
        final filtered = items.where((r) {
          final st = r.status.toUpperCase();
          return switch (_statusFilter) {
            'Open' => st == 'OPEN',
            'Reviewed' => st == 'REVIEWED',
            'Dismissed' => st == 'DISMISSED',
            _ => true,
          };
        }).toList();

        return Column(
          children: [
            if (_selectedListingId != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: Text(
                      'Listing: ${_selectedListingTitle ?? _selectedListingId}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    onDeleted: () => setState(() {
                      _selectedListingId = null;
                      _selectedListingTitle = null;
                    }),
                  ),
                ),
              ),
            _FilterChipsRow(
              options: const ['All', 'Open', 'Reviewed', 'Dismissed'],
              selected: _statusFilter,
              onSelected: (v) => setState(() => _statusFilter = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const EmptyView(
                      icon: Icons.flag_outlined,
                      title: 'No reports found',
                    )
                  : RefreshIndicator(
                      onRefresh: () async => ref.invalidate(
                          adminListingReportsProvider(_selectedListingId)),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final r = filtered[i];
                          return _AdminSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(r.listingTitle,
                                          style: t.titleSmall),
                                    ),
                                    const SizedBox(width: 8),
                                    _chip(context, r.status),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                _chip(context, r.reasonLabel),
                                if ((r.message ?? '').trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(r.message!, style: t.bodyMedium),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  'Reported by ${r.reporterName?.isNotEmpty == true ? r.reporterName : r.reporterEmail}'
                                  '${r.createdAt != null ? ' • ${formatDateTime(r.createdAt!)}' : ''}',
                                  style: t.bodySmall?.copyWith(color: p.muted),
                                ),
                                if (r.status.toUpperCase() == 'OPEN') ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton(
                                        style: _compactOutlined(context),
                                        onPressed: () =>
                                            _updateStatus(r, 'REVIEWED'),
                                        child: const Text('Mark reviewed'),
                                      ),
                                      OutlinedButton(
                                        style: _compactOutlined(context),
                                        onPressed: () =>
                                            _updateStatus(r, 'DISMISSED'),
                                        child: const Text('Dismiss'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateAppStatus(AdminAppReport report, String status) async {
    final res = await guard(
      () => ref.read(adminRemoteProvider).updateAppReportStatus(report.id, status),
    );
    if (!mounted) return;
    res.fold(
      (f) => _snack(context, f.displayMessage),
      (_) {
        ref.invalidate(adminAppReportSummariesProvider);
        ref.invalidate(adminAppReportsProvider(_selectedAppTopic));
        ref.invalidate(adminAppReportsProvider(null));
        _snack(context, 'App report marked $status');
      },
    );
  }

  Widget _buildAppIssues(BuildContext context, AppPalette p, TextTheme t) {
    final summariesAsync = ref.watch(adminAppReportSummariesProvider);
    final reportsAsync = ref.watch(adminAppReportsProvider(_selectedAppTopic));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminAppReportSummariesProvider);
        ref.invalidate(adminAppReportsProvider(_selectedAppTopic));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          Text('Most repeated app issues', style: t.titleMedium),
          const SizedBox(height: 8),
          summariesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(
              e is Failure ? e.displayMessage : e.toString(),
              style: t.bodySmall?.copyWith(color: p.error),
            ),
            data: (summaries) {
              if (summaries.isEmpty) {
                return Text(
                  'No app issues reported yet.',
                  style: t.bodySmall?.copyWith(color: p.muted),
                );
              }
              final sorted = [...summaries]
                ..sort((a, b) => b.reportCount.compareTo(a.reportCount));
              return Column(
                children: [
                  for (final s in sorted) ...[
                    _AdminSurface(
                      padding: const EdgeInsets.all(12),
                      onTap: () => setState(() {
                        _selectedAppTopic =
                            _selectedAppTopic == s.topic ? null : s.topic;
                      }),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(s.topicLabel, style: t.titleSmall),
                          ),
                          const SizedBox(width: 8),
                          _chip(
                            context,
                            '${s.reportCount} report${s.reportCount == 1 ? '' : 's'}',
                          ),
                          if (s.openReportCount > 0) ...[
                            const SizedBox(width: 6),
                            _chip(context, '${s.openReportCount} OPEN'),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('Recent app reports', style: t.titleMedium)),
              if (_selectedAppTopic != null)
                InputChip(
                  label: Text(appReportTopicLabel(_selectedAppTopic!)),
                  onDeleted: () => setState(() => _selectedAppTopic = null),
                ),
            ],
          ),
          const SizedBox(height: 8),
          reportsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => ErrorView(
              failure: e is Failure
                  ? e
                  : Failure(type: FailureType.unknown, message: e.toString()),
              onRetry: () =>
                  ref.invalidate(adminAppReportsProvider(_selectedAppTopic)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const EmptyView(
                  icon: Icons.bug_report_outlined,
                  title: 'No app reports',
                );
              }
              return Column(
                children: [
                  for (final r in items) ...[
                    _AdminSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(r.topicLabel, style: t.titleSmall),
                              ),
                              _chip(context, r.status),
                            ],
                          ),
                          if ((r.message ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(r.message!, style: t.bodyMedium),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'By ${r.reporterName?.isNotEmpty == true ? r.reporterName : r.reporterEmail}'
                            '${r.platform != null ? ' • ${r.platform}' : ''}'
                            '${r.createdAt != null ? ' • ${formatDateTime(r.createdAt!)}' : ''}',
                            style: t.bodySmall?.copyWith(color: p.muted),
                          ),
                          if (r.status.toUpperCase() == 'OPEN') ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton(
                                  style: _compactOutlined(context),
                                  onPressed: () =>
                                      _updateAppStatus(r, 'REVIEWED'),
                                  child: const Text('Mark reviewed'),
                                ),
                                OutlinedButton(
                                  style: _compactOutlined(context),
                                  onPressed: () =>
                                      _updateAppStatus(r, 'DISMISSED'),
                                  child: const Text('Dismiss'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Shared Dialogs & Widgets ────────────────────────────────────────────────

ButtonStyle _compactOutlined(BuildContext context) => OutlinedButton.styleFrom(
      minimumSize: const Size(0, 38),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

Future<String?> _askReason(
  BuildContext context, {
  required String title,
  required String hint,
  required String confirmLabel,
}) async {
  final c = TextEditingController();
  final res = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        maxLines: 3,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text.trim()),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  c.dispose();
  return res;
}

Future<bool?> _confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) =>
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: context.palette.error,
                  )
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final f in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: selected == f,
                selectedColor: p.ink,
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected == f ? p.canvas : p.body,
                    ),
                backgroundColor: p.surfaceAlt,
                side: BorderSide(color: selected == f ? p.ink : p.line),
                showCheckmark: false,
                onSelected: (_) => onSelected(f),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(Icons.search_rounded, color: p.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: p.line),
        ),
        isDense: true,
        filled: true,
        fillColor: p.surfaceAlt,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
      child: _SearchField(hint: hint, onChanged: onChanged),
    );
  }
}

Widget _chip(BuildContext context, String text) {
  final p = context.palette;
  final upper = text.toUpperCase();
  final (bg, fg) = switch (upper) {
    'ACTIVE' || 'APPROVED' || 'VERIFIED' || 'VISIBLE' || 'FEATURED' => (
        p.verifiedBg,
        p.verified,
      ),
    'PENDING' || 'RENTED' => (p.surfaceAlt, p.ink),
    'SUSPENDED' ||
    'BLOCKED' ||
    'REJECTED' ||
    'HIDDEN' ||
    'INACTIVE' ||
    'UNVERIFIED' =>
      (p.primarySoft, p.primarySoftText),
    'ADMIN' => (p.ink, p.canvas),
    _ => (p.surfaceAlt, p.body),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      color: bg,
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
    ),
  );
}

void _snack(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
