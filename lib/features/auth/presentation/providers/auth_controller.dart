import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_providers.dart';

enum AuthStatus {
  /// App just started; restoring the session (splash is shown).
  unknown,
  authenticated,
  unauthenticated,
}

class AuthState {
  const AuthState._(this.status, this.user);
  const AuthState.unknown() : this._(AuthStatus.unknown, null);
  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);
  const AuthState.authenticated(AuthUser user) : this._(AuthStatus.authenticated, user);

  final AuthStatus status;
  final AuthUser? user;
}

/// Single source of truth for "who is logged in". The router listens to this.
class AuthController extends Notifier<AuthState> {
  StreamSubscription<void>? _expiredSub;

  /// Account just created: tokens are saved, but the app waits on the OTP screen
  /// (verify now or later) before entering the logged-in area.
  AuthUser? _pending;
  bool get hasPendingRegistration => _pending != null;
  String? get pendingEmail => _pending?.email;

  @override
  AuthState build() {
    // The network layer fires this when a refresh token is rejected.
    _expiredSub = ref.read(sessionEventsProvider).expired.listen((_) {
      state = const AuthState.unauthenticated();
    });
    ref.onDispose(() => _expiredSub?.cancel());

    Future.microtask(_bootstrap);
    return const AuthState.unknown();
  }

  Future<void> _bootstrap() async {
    final started = DateTime.now();
    final result = await ref.read(restoreSessionUseCaseProvider)();

    final remaining = AppConfig.splashMinDuration - DateTime.now().difference(started);
    if (!remaining.isNegative) await Future<void>.delayed(remaining);

    // Restore only fills the initial unknown state. If the user already logged
    // in/out while it was running, never clobber that newer decision.
    if (state.status != AuthStatus.unknown) return;

    state = result.fold(
      (_) => const AuthState.unauthenticated(),
      (user) =>
          user == null ? const AuthState.unauthenticated() : AuthState.authenticated(user),
    );
  }

  /// Returns null on success, or the [Failure] to show.
  Future<Failure?> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final result = await ref.read(loginUseCaseProvider)(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    return _handle(result);
  }

  Future<Failure?> register({
    required String fullName,
    required String email,
    required String password,
    required bool termsAccepted,
  }) async {
    final result = await ref.read(registerUseCaseProvider)(
      fullName: fullName,
      email: email,
      password: password,
      termsAccepted: termsAccepted,
    );
    switch (result) {
      case Success(:final data):
        _pending = data.user;
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  /// Leave the OTP step and enter the app (verified or "verify later"). Tokens are already stored.
  void completeRegistration({bool verified = false}) {
    final u = _pending;
    if (u == null) return;
    _pending = null;
    state = AuthState.authenticated(verified ? u.copyWith(emailVerified: true) : u);
  }

  Future<void> logout() async {
    await ref.read(logoutUseCaseProvider)();
    state = const AuthState.unauthenticated();
  }

  /// After the user edits their name so headers update immediately.
  void updateName(String fullName) {
    final u = state.user;
    if (u == null) return;
    state = AuthState.authenticated(AuthUser(
      email: u.email,
      fullName: fullName,
      role: u.role,
      emailVerified: u.emailVerified,
    ));
  }

  /// After GET /auth/verify-email or resend flows.
  void markEmailVerified() {
    final user = state.user;
    if (user != null) state = AuthState.authenticated(user.copyWith(emailVerified: true));
  }

  Failure? _handle(Result<AuthSession> result) {
    switch (result) {
      case Success(:final data):
        state = AuthState.authenticated(data.user);
        return null;
      case Err(:final failure):
        return failure;
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Changes when a different user logs in/out; per-user lists watch this to reset.
final currentUserKeyProvider = Provider<String?>(
  (ref) => ref.watch(authControllerProvider.select((s) => s.user?.email)),
);
