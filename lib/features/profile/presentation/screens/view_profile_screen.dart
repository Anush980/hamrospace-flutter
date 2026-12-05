import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/profile/presentation/widgets/user_avatar.dart';
import 'package:image_picker/image_picker.dart';

/// "Show profile": photo, about, contact details. Photo upload lives here.
class ViewProfileScreen extends ConsumerStatefulWidget {
  const ViewProfileScreen({super.key});

  @override
  ConsumerState<ViewProfileScreen> createState() => _ViewProfileScreenState();
}

class _ViewProfileScreenState extends ConsumerState<ViewProfileScreen> {
  bool _uploading = false;

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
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
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          TextButton(onPressed: () => context.push(AppRoutes.editProfile), child: const Text('Edit')),
          const SizedBox(width: 4),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          failure: e is Failure ? e : const Failure(type: FailureType.unknown, message: 'Could not load your profile.'),
          onRetry: () => ref.invalidate(myProfileProvider),
        ),
        data: (u) => _body(context, u),
      ),
    );
  }

  Widget _body(BuildContext context, UserProfile u) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    Widget row(IconData icon, String label, String? value) => (value == null || value.trim().isEmpty)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 20, color: p.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: t.bodySmall),
                  const SizedBox(height: 2),
                  Text(value, style: t.bodyLarge?.copyWith(color: p.ink)),
                ]),
              ),
            ]),
          );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Center(
          child: Stack(children: [
            UserAvatar(name: u.displayName, imageUrl: u.profileImageUrl, size: 112),
            if (_uploading)
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle),
                  child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: p.primary,
                shape: CircleBorder(side: BorderSide(color: p.canvas, width: 3)),
                child: IconButton(
                  tooltip: 'Change photo',
                  icon: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 20),
                  onPressed: _uploading ? null : () => _photoOptions((u.profileImageUrl ?? '').isNotEmpty),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Center(child: Text(u.displayName, style: t.headlineMedium, textAlign: TextAlign.center)),
        const SizedBox(height: 4),
        Center(child: Text(u.email, style: t.bodyMedium)),
        const SizedBox(height: 10),
        Center(
          child: Wrap(spacing: 6, children: [
            if (u.isEmailVerified) const AppTag('Email verified', verified: true),
            if (u.role == UserRole.admin) const AppTag('Admin'),
          ]),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.line),
          ),
          child: Column(children: [
            row(Icons.info_outline_rounded, 'About', u.bio),
            row(Icons.phone_outlined, 'Phone', u.phoneNumber),
            row(Icons.place_outlined, u.addressType?.label ?? 'Address', u.address),
            row(Icons.translate_rounded, 'Language', u.preferredLanguage?.label),
            row(Icons.calendar_today_outlined, 'Member since', u.createdAt == null ? null : formatDate(u.createdAt!)),
          ]),
        ),
        const SizedBox(height: 20),
        AppButton(label: 'Edit profile', onPressed: () => context.push(AppRoutes.editProfile)),
      ],
    );
  }
}
