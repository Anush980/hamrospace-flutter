import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/auth_scaffold.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.from});

  final String? from;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _terms = false;
  bool _termsError = false;
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _clearFailure([String? _]) {
    if (_failure != null) setState(() => _failure = null);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState!.validate();
    setState(() => _termsError = !_terms);
    if (!valid || !_terms) return;

    setState(() {
      _loading = true;
      _failure = null;
    });
    final failure = await ref.read(authControllerProvider.notifier).register(
          fullName: _name.text,
          email: _email.text,
          password: _password.text,
          termsAccepted: _terms,
        );
    if (!mounted) return;
    if (failure == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created.')),
      );
      // Account created: ask for the email OTP right away (the user may verify later).
      context.pushReplacement(AppRoutes.verifyEmailWith(widget.from));
      return;
    }
    setState(() {
      _loading = false;
      _failure = failure;
    });
  }

  void _close() => widget.from != null && context.canPop()
      ? context.pop()
      : context.go(AppRoutes.explore);

  @override
  Widget build(BuildContext context) {
    // A logged-in user must never see the registration form.
    final authStatus = ref.watch(authControllerProvider.select((s) => s.status));
    if (authStatus == AuthStatus.authenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final dest = widget.from;
        if (dest != null) {
          context.canPop() ? context.pop() : context.go(dest);
        } else {
          context.go(AppRoutes.explore);
        }
      });
    }

    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final f = _failure;
    final hasFieldErrors = f != null && f.fieldErrors.isNotEmpty;

    return AuthScaffold(
      title: 'Create your account',
      subtitle: 'It takes less than a minute.',
      onClose: _loading ? null : _close,
      footer: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('Already have an account?', style: t.bodyMedium),
        TextButton(
          onPressed: _loading ? null : () => context.pushReplacement(AppRoutes.loginWith(widget.from)),
          child: const Text('Log in'),
        ),
      ]),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (f != null && !hasFieldErrors) ...[
              ErrorBanner(f.displayMessage),
              const SizedBox(height: 16),
            ],
            AppTextField(
              label: 'Full name',
              controller: _name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: Validators.fullName,
              errorText: f?.errorFor('fullName'),
              onChanged: _clearFailure,
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Email',
              controller: _email,
              hint: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
              errorText: f?.errorFor('email'),
              onChanged: _clearFailure,
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Password',
              controller: _password,
              hint: '8 to 50 characters',
              isPassword: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: Validators.password,
              errorText: f?.errorFor('password'),
              onChanged: _clearFailure,
              enabled: !_loading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Confirm password',
              controller: _confirm,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: (v) => v == _password.text ? null : 'Passwords do not match',
              onSubmitted: (_) => _submit(),
              enabled: !_loading,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _terms,
                  onChanged: _loading
                      ? null
                      : (v) => setState(() {
                            _terms = v ?? false;
                            _termsError = false;
                          }),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('I agree to the Terms of Service and Privacy Policy.',
                        style: t.bodyMedium),
                  ),
                ),
              ],
            ),
            if (_termsError)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text('Please accept the terms to continue.',
                    style: t.bodySmall?.copyWith(color: p.error, fontSize: 12)),
              ),
            const SizedBox(height: 20),
            AppButton(label: 'Create account', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
