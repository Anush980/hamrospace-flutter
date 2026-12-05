import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';

/// `PATCH /v1/profile/me`
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Personal information')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          failure: e is Failure ? e : const Failure(type: FailureType.unknown, message: 'Could not load your profile.'),
          onRetry: () => ref.invalidate(myProfileProvider),
        ),
        data: (u) => _Form(profile: u),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.profile});
  final UserProfile profile;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName ?? '');
  late final _phone = TextEditingController(text: widget.profile.phoneNumber ?? '');
  late final _address = TextEditingController(text: widget.profile.address ?? '');
  late final _bio = TextEditingController(text: widget.profile.bio ?? '');
  late AddressType? _addressType = widget.profile.addressType;
  late AppLanguage? _language = widget.profile.preferredLanguage;
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_key.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await ref.read(updateProfileProvider)(ProfileUpdateParams(
      fullName: _name.text.trim(),
      phoneNumber: _opt(_phone),
      address: _opt(_address),
      addressType: _addressType,
      bio: _opt(_bio),
      preferredLanguage: _language,
    ));
    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        ref.invalidate(myProfileProvider);
        ref.read(authControllerProvider.notifier).updateName(data.fullName ?? _name.text.trim());
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated.')));
      case Err(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final f = _failure;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Form(
        key: _key,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (f != null && f.fieldErrors.isEmpty) ...[ErrorBanner(f.displayMessage), const SizedBox(height: 16)],
          AppTextField(
            label: 'Full name',
            controller: _name,
            validator: Validators.fullName,
            errorText: f?.errorFor('fullName'),
            enabled: !_loading,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Phone number',
            controller: _phone,
            keyboardType: TextInputType.phone,
            errorText: f?.errorFor('phoneNumber'),
            enabled: !_loading,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 130,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Address type', style: t.labelMedium),
                const SizedBox(height: 6),
                DropdownButtonFormField<AddressType>(
                  value: _addressType,
                  isExpanded: true,
                  hint: const Text('Select'),
                  items: [for (final a in AddressType.values) DropdownMenuItem(value: a, child: Text(a.label))],
                  onChanged: _loading ? null : (v) => setState(() => _addressType = v),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: 'Address',
                controller: _address,
                errorText: f?.errorFor('address'),
                enabled: !_loading,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Text('Language', style: t.labelMedium),
          const SizedBox(height: 6),
          DropdownButtonFormField<AppLanguage>(
            value: _language,
            isExpanded: true,
            hint: const Text('Select'),
            items: [for (final l in AppLanguage.values) DropdownMenuItem(value: l, child: Text(l.label))],
            onChanged: _loading ? null : (v) => setState(() => _language = v),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'About you',
            controller: _bio,
            maxLines: 4,
            hint: 'Tell hosts and guests a little about yourself',
            errorText: f?.errorFor('bio'),
            enabled: !_loading,
          ),
          const SizedBox(height: 24),
          AppButton(label: 'Save', loading: _loading, onPressed: _save),
        ]),
      ),
    );
  }
}
