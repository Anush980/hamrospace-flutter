import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_providers.dart';
import 'package:hamrospace/features/auth/presentation/widgets/auth_scaffold.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await ref.read(resetPasswordUseCaseProvider)(
      email: _email.text,
      token: _code.text,
      newPassword: _password.text,
    );
    if (!mounted) return;
    switch (result) {
      case Success():
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Password updated. Please log in.')));
        context.go(AppRoutes.login);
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
    return AuthScaffold(
      title: 'Reset password',
      subtitle: 'Enter the code from your email and choose a new password.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (f != null && f.fieldErrors.isEmpty) ...[
              ErrorBanner(f.displayMessage),
              const SizedBox(height: 16),
            ],
            AppTextField(
              label: 'Email',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.email,
              errorText: f?.errorFor('email'),
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Code',
              controller: _code,
              textInputAction: TextInputAction.next,
              validator: (v) => Validators.required(v, 'Enter the code from your email'),
              errorText: f?.errorFor('token'),
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'New password',
              controller: _password,
              hint: '8 to 50 characters',
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: Validators.password,
              errorText: f?.errorFor('newPassword'),
              onSubmitted: (_) => _submit(),
              enabled: !_loading,
            ),
            const SizedBox(height: 24),
            AppButton(label: 'Update password', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
