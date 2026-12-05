import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_providers.dart';

/// `POST /v1/auth/change-password` (the server returns fresh tokens, which are stored).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _key = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_key.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await ref.read(changePasswordUseCaseProvider)(
      currentPassword: _current.text,
      newPassword: _new.text,
    );
    if (!mounted) return;
    switch (result) {
      case Success():
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed.')));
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
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Form(
          key: _key,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (f != null && f.fieldErrors.isEmpty) ...[ErrorBanner(f.displayMessage), const SizedBox(height: 16)],
            AppTextField(
              label: 'Current password',
              controller: _current,
              isPassword: true,
              validator: Validators.loginPassword,
              errorText: f?.errorFor('currentPassword'),
              textInputAction: TextInputAction.next,
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'New password',
              controller: _new,
              hint: '8 to 50 characters',
              isPassword: true,
              validator: Validators.password,
              errorText: f?.errorFor('newPassword'),
              textInputAction: TextInputAction.next,
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Confirm new password',
              controller: _confirm,
              isPassword: true,
              validator: (v) => v == _new.text ? null : 'Passwords do not match',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              enabled: !_loading,
            ),
            const SizedBox(height: 24),
            AppButton(label: 'Update password', loading: _loading, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}
