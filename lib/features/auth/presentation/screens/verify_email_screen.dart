import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_providers.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';

/// Email OTP step. Shown right after sign-up (the user can "Verify later"),
/// and from Profile when the email is still unverified.
/// API: POST /v1/auth/verify-email?token=<code>, POST /v1/auth/resend-verification.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, this.from});
  final String? from;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const _cooldownSeconds = 30;

  final _code = TextEditingController();
  late final bool _signingUp = ref.read(authControllerProvider.notifier).hasPendingRegistration;
  Timer? _timer;
  int _cooldown = _cooldownSeconds;
  bool _loading = false;
  bool _resending = false;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  /// Sign-up flow: go into the app. Opened from Profile: just go back.
  void _leave() {
    if (_signingUp) {
      // Keep whatever was underneath (e.g. Home) so closing the destination
      // returns there instead of leaving it as the only route.
      final dest = widget.from ?? AppRoutes.explore;
      context.canPop() ? context.pushReplacement(dest) : context.go(dest);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.explore);
    }
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    final code = _code.text.trim();
    if (code.length < 4) {
      setState(() => _failure = const Failure(type: FailureType.validation, message: 'Enter the code from your email.'));
      return;
    }
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await ref.read(verifyEmailUseCaseProvider)(code);
    if (!mounted) return;
    switch (result) {
      case Success():
        final auth = ref.read(authControllerProvider.notifier);
        if (auth.hasPendingRegistration) {
          auth.completeRegistration(verified: true);
        } else {
          auth.markEmailVerified();
        }
        ref.invalidate(myProfileProvider);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email verified. Welcome to HamroSpace!')));
        _leave();
      case Err(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _failure = null;
    });
    final result = await ref.read(resendVerificationUseCaseProvider)();
    if (!mounted) return;
    setState(() => _resending = false);
    switch (result) {
      case Success():
        _startCooldown();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A new code is on its way.')));
      case Err(:final failure):
        setState(() => _failure = failure);
    }
  }

  void _later() {
    final auth = ref.read(authControllerProvider.notifier);
    if (auth.hasPendingRegistration) auth.completeRegistration();
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final auth = ref.watch(authControllerProvider);
    final email = ref.read(authControllerProvider.notifier).pendingEmail ?? auth.user?.email ?? 'your email';

    return PopScope(
      // While signing up the only exits are "Verify" and "Verify later".
      canPop: !_signingUp,
      child: Scaffold(
        appBar: AppBar(automaticallyImplyLeading: !_signingUp),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
                  child: Icon(Icons.mark_email_unread_outlined, size: 38, color: p.primarySoftText),
                ),
              ),
              const SizedBox(height: 24),
              Text('Check your email', style: t.headlineLarge, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'We sent a verification code to '),
                  TextSpan(text: email, style: t.bodyLarge?.copyWith(color: p.ink, fontWeight: FontWeight.w700)),
                ]),
                style: t.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              if (_failure != null) ...[ErrorBanner(_failure!.displayMessage), const SizedBox(height: 16)],
              TextField(
                controller: _code,
                autofocus: true,
                enabled: !_loading,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 8,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  if (_failure != null) setState(() => _failure = null);
                },
                onSubmitted: (_) => _verify(),
                style: t.displayLarge?.copyWith(fontSize: 32, letterSpacing: 10, color: p.ink),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '\u2022 \u2022 \u2022 \u2022 \u2022 \u2022',
                  hintStyle: t.displayLarge?.copyWith(fontSize: 28, letterSpacing: 6, color: p.inputBorder),
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
              const SizedBox(height: 20),
              AppButton(label: 'Verify', loading: _loading, onPressed: _verify),
              const SizedBox(height: 4),
              AppButton(
                label: _cooldown > 0 ? 'Resend code in ${_cooldown}s' : 'Resend code',
                variant: AppButtonVariant.ghost,
                loading: _resending,
                onPressed: _cooldown > 0 || _loading ? null : _resend,
              ),
              const SizedBox(height: 8),
              AppButton(
                label: _signingUp ? 'Verify later' : 'Not now',
                variant: AppButtonVariant.secondary,
                onPressed: _loading ? null : _later,
              ),
              const SizedBox(height: 16),
              Text(
                'You can browse and save places without verifying. Verify to book and list places.',
                style: t.bodySmall,
                textAlign: TextAlign.center,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
