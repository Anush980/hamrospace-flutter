import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/mock/mock_store.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});
  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  @override
  void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'Users'), Tab(text: 'Listings'), Tab(text: 'Reviews')]),
      ),
      body: Column(children: [
        if (AppConfig.useMockApi)
          Container(
            width: double.infinity, padding: const EdgeInsets.all(10), color: p.primarySoft,
            child: Text('Mock mode: changes are local. Switch to real API with --dart-define=USE_MOCK_API=false',
                style: TextStyle(color: p.primarySoftText, fontSize: 12)),
          ),
        Expanded(child: TabBarView(controller: _tabs, children: const [_UsersTab(), _ListingsTab(), _ReviewsTab()])),
      ]),
    );
  }
}

class _UsersTab extends StatelessWidget {
  const _UsersTab();
  @override
  Widget build(BuildContext context) {
    final users = [MockStore.demoAdmin, MockStore.demoUser,
      const _U(email: 'sita@mail.com', name: 'Sita Karki', role: 'USER'),
      const _U(email: 'ramesh@mail.com', name: 'Ramesh Maharjan', role: 'USER')];
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final u = users[i];
        final email = u is _U ? u.email : (u as dynamic).email as String;
        final name = u is _U ? u.name : (u as dynamic).fullName as String;
        final role = u is _U ? u.role : (u as dynamic).role.name.toUpperCase();
        return _AdminCard(title: name, subtitle: email, trailing: role);
      },
    );
  }
}
class _U { const _U({required this.email, required this.name, required this.role}); final String email; final String name; final String role; }

class _ListingsTab extends StatefulWidget {
  const _ListingsTab();
  @override
  State<_ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends State<_ListingsTab> {
  @override
  Widget build(BuildContext context) {
    final listings = MockStore.instance.listings;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: listings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final l = listings[i];
        return _AdminCard(
          title: l.title,
          subtitle: '${l.address} • Rs ${l.rent}/mo',
          trailing: l.verified ? 'VERIFIED' : 'UNVERIFIED',
          action: TextButton(
            onPressed: () {
              final idx = MockStore.instance.listings.indexWhere((e) => e.id == l.id);
              if (idx < 0) return;
              final old = MockStore.instance.listings[idx];
              MockStore.instance.listings[idx] = ListingDetail(
                id: old.id, title: old.title, description: old.description, tagline: old.tagline, rent: old.rent, deposit: old.deposit, address: old.address, latitude: old.latitude, longitude: old.longitude, status: old.status, pricingType: old.pricingType, verified: !old.verified, maxGuests: old.maxGuests, bedrooms: old.bedrooms, beds: old.beds, bathrooms: old.bathrooms, areaSqFt: old.areaSqFt, propertyType: old.propertyType, roomType: old.roomType, availableFrom: old.availableFrom, minStayMonths: old.minStayMonths, available: old.available, averageRating: old.averageRating, reviewCount: old.reviewCount, houseRules: old.houseRules, images: old.images, amenities: old.amenities, host: old.host, createdAt: old.createdAt, updatedAt: DateTime.now(), rejectionReason: old.rejectionReason,
              );
              setState(() {});
            },
            child: Text(l.verified ? 'Unverify' : 'Verify'),
          ),
        );
      },
    );
  }
}

class _ReviewsTab extends StatefulWidget {
  const _ReviewsTab();
  @override
  State<_ReviewsTab> createState() => _ReviewsTabState();
}
class _ReviewsTabState extends State<_ReviewsTab> {
  @override
  Widget build(BuildContext context) {
    final reviews = MockStore.instance.reviews;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reviews.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = reviews[i];
        return _AdminCard(
          title: '${r.authorName ?? 'User'} • ${r.rating}/5',
          subtitle: r.comment ?? '',
          trailing: r.hidden ? 'HIDDEN' : 'VISIBLE',
          action: TextButton(
            onPressed: () {
              final idx = MockStore.instance.reviews.indexWhere((e) => e.id == r.id);
              if (idx < 0) return;
              final old = MockStore.instance.reviews[idx];
              MockStore.instance.reviews[idx] = Review(id: old.id, listingId: old.listingId, authorId: old.authorId, authorName: old.authorName, rating: old.rating, comment: old.comment, hidden: !old.hidden, createdAt: old.createdAt);
              setState(() {});
            },
            child: Text(r.hidden ? 'Unhide' : 'Hide'),
          ),
        );
      },
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.title, required this.subtitle, required this.trailing, this.action});
  final String title; final String subtitle; final String trailing; final Widget? action;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          if (subtitle.isNotEmpty) ...[const SizedBox(height: 2), Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.muted))],
        ])),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(trailing, style: TextStyle(fontSize: 11, color: p.muted, fontWeight: FontWeight.w600)),
          if (action != null) action!,
        ]),
      ]),
    );
  }
}
