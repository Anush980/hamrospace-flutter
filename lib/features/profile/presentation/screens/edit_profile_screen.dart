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
          failure: e is Failure
              ? e
              : const Failure(
                  type: FailureType.unknown,
                  message: 'Could not load your profile.'),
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
  late final _phone =
      TextEditingController(text: widget.profile.phoneNumber ?? '');
  late final _whatsapp =
      TextEditingController(text: widget.profile.whatsappNumber ?? '');
  late final _payoutKhalti =
      TextEditingController(text: widget.profile.payoutKhaltiNumber ?? '');
  late final _payoutAccount =
      TextEditingController(text: widget.profile.payoutAccountDetails ?? '');
  late final _address =
      TextEditingController(text: widget.profile.address ?? '');
  late final _bio = TextEditingController(text: widget.profile.bio ?? '');
  AddressType? _addressType;
  bool _loading = false;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _addressType = widget.profile.addressType;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _whatsapp, _payoutKhalti, _payoutAccount, _address, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _opt(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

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
      whatsappNumber: _opt(_whatsapp),
      payoutKhaltiNumber: _opt(_payoutKhalti),
      payoutAccountDetails: _opt(_payoutAccount),
      addressType: _addressType,
      address: _opt(_address),
      bio: _opt(_bio),
    ));
    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        ref.invalidate(myProfileProvider);
        ref
            .read(authControllerProvider.notifier)
            .updateName(data.fullName ?? _name.text.trim());
        context.pop();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated.')));
      case Err(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = _failure;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Form(
        key: _key,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (f != null && f.fieldErrors.isEmpty) ...[
            ErrorBanner(f.displayMessage),
            const SizedBox(height: 16)
          ],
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
          AppTextField(
            label: 'WhatsApp number (optional)',
            hint: 'Leave empty if same as phone number',
            controller: _whatsapp,
            keyboardType: TextInputType.phone,
            errorText: f?.errorFor('whatsappNumber'),
            enabled: !_loading,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          Text('Address type', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final type in AddressType.values)
              ChoiceChip(
                label: Text(switch (type) {
                  AddressType.home => 'Home',
                  AddressType.office => 'Office',
                  AddressType.work => 'Work',
                }),
                selected: _addressType == type,
                onSelected: _loading
                    ? null
                    : (_) => setState(() {
                          _addressType = _addressType == type ? null : type;
                        }),
              ),
          ]),
          if (f?.errorFor('addressType') != null) ...[
            const SizedBox(height: 6),
            Text(
              f!.errorFor('addressType')!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          AppTextField(
            label: 'Address',
            controller: _address,
            errorText: f?.errorFor('address'),
            enabled: !_loading,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Bio',
            controller: _bio,
            maxLines: 4,
            hint: 'Write a short bio about yourself',
            errorText: f?.errorFor('bio'),
            enabled: !_loading,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Payout Khalti number (for hosts)',
            hint: 'Khalti wallet number to receive payouts',
            controller: _payoutKhalti,
            keyboardType: TextInputType.phone,
            errorText: f?.errorFor('payoutKhaltiNumber'),
            enabled: !_loading,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Bank / payout details (optional)',
            hint: 'Bank name, account number, or eSewa/Khalti note',
            controller: _payoutAccount,
            maxLines: 2,
            errorText: f?.errorFor('payoutAccountDetails'),
            enabled: !_loading,
          ),
          const SizedBox(height: 24),
          AppButton(label: 'Save', loading: _loading, onPressed: _save),
        ]),
      ),
    );
  }
}
