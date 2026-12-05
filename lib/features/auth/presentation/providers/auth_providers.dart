import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:hamrospace/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:hamrospace/features/auth/domain/repositories/auth_repository.dart';
import 'package:hamrospace/features/auth/domain/usecases/auth_usecases.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.useMockApi) return MockAuthRepository();
  return AuthRepositoryImpl(
    remote: AuthRemoteDataSource(ref.watch(apiClientProvider)),
    tokens: ref.watch(tokenStorageProvider),
  );
});

final loginUseCaseProvider = Provider((ref) => LoginUseCase(ref.watch(authRepositoryProvider)));
final registerUseCaseProvider =
    Provider((ref) => RegisterUseCase(ref.watch(authRepositoryProvider)));
final logoutUseCaseProvider = Provider((ref) => LogoutUseCase(ref.watch(authRepositoryProvider)));
final forgotPasswordUseCaseProvider =
    Provider((ref) => ForgotPasswordUseCase(ref.watch(authRepositoryProvider)));
final resetPasswordUseCaseProvider =
    Provider((ref) => ResetPasswordUseCase(ref.watch(authRepositoryProvider)));
final changePasswordUseCaseProvider =
    Provider((ref) => ChangePasswordUseCase(ref.watch(authRepositoryProvider)));
final verifyEmailUseCaseProvider =
    Provider((ref) => VerifyEmailUseCase(ref.watch(authRepositoryProvider)));
final resendVerificationUseCaseProvider =
    Provider((ref) => ResendVerificationUseCase(ref.watch(authRepositoryProvider)));
final restoreSessionUseCaseProvider = Provider((ref) => RestoreSessionUseCase(
      ref.watch(authRepositoryProvider),
      ref.watch(profileRepositoryProvider),
    ));
