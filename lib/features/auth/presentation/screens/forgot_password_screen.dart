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

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await ref.read(forgotPasswordUseCaseProvider)(_email.text);
    if (!mounted) return;
    switch (result) {
      case Success():
        setState(() => _loading = false);
        context.pushReplacement(AppRoutes.resetPassword, extra: _email.text.trim());
      case Err(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Forgot password?',
      subtitle: 'Enter your email and we will send you a code to reset it.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_failure != null) ...[
              ErrorBanner(_failure!.displayMessage),
              const SizedBox(height: 16),
            ],
            AppTextField(
              label: 'Email',
              controller: _email,
              hint: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
              onSubmitted: (_) => _submit(),
              enabled: !_loading,
            ),
            const SizedBox(height: 24),
            AppButton(label: 'Send code', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
