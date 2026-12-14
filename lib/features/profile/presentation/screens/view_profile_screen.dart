import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/image_pick.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/profile/presentation/widgets/user_avatar.dart';

/// Profile details: photo, name, email, verified tag, info rows, edit action.
class ViewProfileScreen extends ConsumerStatefulWidget {
  const ViewProfileScreen({super.key});

  @override
  ConsumerState<ViewProfileScreen> createState() => _ViewProfileScreenState();
}

class _ViewProfileScreenState extends ConsumerState<ViewProfileScreen> {
  bool _uploading = false;

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickPhoto() async {
    final picked = await pickSingleImage(context, maxWidth: 1024, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    final result = await ref.read(uploadProfileImageProvider)(picked.path);
    if (!mounted) return;
    setState(() => _uploading = false);
    switch (result) {
      case Success():
        ref.invalidate(myProfileProvider);
        _snack('Photo updated.');
      case Err(:final failure):
        _snack(failure.displayMessage);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _uploading = true);
    final result = await ref.read(removeProfileImageProvider)();
    if (!mounted) return;
    setState(() => _uploading = false);
    switch (result) {
      case Success():
        ref.invalidate(myProfileProvider);
        _snack('Photo removed.');
      case Err(:final failure):
        _snack(failure.displayMessage);
    }
  }

  void _photoOptions(bool hasPhoto) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose a photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto();
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Remove photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          failure: e is Failure
              ? e
              : const Failure(type: FailureType.unknown, message: 'Could not load your profile.'),
          onRetry: () => ref.invalidate(myProfileProvider),
        ),
        data: (u) => _body(context, u),
      ),
    );
  }

  Widget _body(BuildContext context, UserProfile u) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    Widget infoRow(String label, String? value) {
      final v = value?.trim();
      if (v == null || v.isEmpty) return const SizedBox.shrink();
      return Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(label, style: t.bodyMedium?.copyWith(color: p.muted)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(v, style: t.bodyMedium?.copyWith(color: p.ink))),
          ],
        ),
      );
    }

    final rows = <Widget>[
      infoRow('About', u.bio),
      infoRow('Phone', u.phoneNumber),
      infoRow('Home', u.address),
      infoRow('Member since', u.createdAt == null ? null : formatDate(u.createdAt!)),
    ].where((w) => w is! SizedBox).toList();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const SizedBox(height: 8),
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    UserAvatar(name: u.displayName, imageUrl: u.profileImageUrl, size: 96),
                    if (_uploading)
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Color(0x66000000),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Material(
                        color: p.surface,
                        shape: CircleBorder(side: BorderSide(color: p.line)),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _uploading ? null : () => _photoOptions(u.profileImageUrl != null),
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(Icons.camera_alt_outlined, size: 18, color: p.ink),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(u.displayName, style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(u.email, style: t.bodyMedium?.copyWith(color: p.muted), textAlign: TextAlign.center),
              if (u.isEmailVerified) ...[
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E6F4A).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Email verified',
                      style: t.labelSmall?.copyWith(
                        color: const Color(0xFF3FAE78),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              if (rows.isNotEmpty)
                Container(
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        rows[i],
                        if (i != rows.length - 1)
                          Divider(height: 1, indent: 16, endIndent: 16, color: p.line),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: AppButton(
              label: 'Edit profile',
              onPressed: () => context.push(AppRoutes.editProfile),
            ),
          ),
        ),
      ],
    );
  }
}
