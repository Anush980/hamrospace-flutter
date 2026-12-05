import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/utils/validators.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/auth_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});

  /// Where to return after login (set when opened from inside the app).
  final String? from;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _rememberMe = true;
  bool _loading = false;
  Failure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clearFailure([String? _]) {
    if (_failure != null) setState(() => _failure = null);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final failure = await ref.read(authControllerProvider.notifier).login(
          email: _email.text,
          password: _password.text,
          rememberMe: _rememberMe,
        );
    if (!mounted) return;
    if (failure == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logged in successfully.')),
      );
      final dest = widget.from;
      if (dest != null) {
        context.canPop() ? context.pop() : context.go(dest);
      } else {
        context.go(AppRoutes.explore);
      }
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
    // Safety net: if auth becomes authenticated while this screen is up (or the
    // screen is somehow shown to an already-logged-in user), leave immediately.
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

    final f = _failure;
    final hasFieldErrors = f != null && f.fieldErrors.isNotEmpty;
    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Log in to book places, save favourites and list your own.',
      onClose: _loading ? null : _close,
      footer: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('New to HamroSpace?', style: Theme.of(context).textTheme.bodyMedium),
        TextButton(
          onPressed: _loading ? null : () => context.pushReplacement(AppRoutes.registerWith(widget.from)),
          child: const Text('Create account'),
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
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: Validators.loginPassword,
              errorText: f?.errorFor('password'),
              onChanged: _clearFailure,
              onSubmitted: (_) => _submit(),
              enabled: !_loading,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: _rememberMe,
                  onChanged: _loading ? null : (v) => setState(() => _rememberMe = v ?? false),
                ),
                Text('Remember me', style: Theme.of(context).textTheme.bodyMedium),
                const Spacer(),
                TextButton(
                  onPressed: _loading ? null : () => context.push(AppRoutes.forgotPassword),
                  child: const Text('Forgot password?'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(label: 'Log in', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
