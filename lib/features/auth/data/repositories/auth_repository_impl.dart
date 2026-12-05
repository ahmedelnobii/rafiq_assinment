import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/dio_failure_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/realtime/pusher_realtime_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_request_models.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._remote,
    this._storage,
    this._realtimeService,
  );

  final AuthRemoteDataSource _remote;
  final SecureStorageService _storage;
  final PusherRealtimeService _realtimeService;

  @override
  Future<Either<Failure, UserModel?>> getCachedSession() async {
    try {
      final token = await _storage.getToken();
      if (token == null || token.isEmpty) {
        return const Right(null);
      }
      final cachedJson = await _storage.getCachedUserJson();
      if (cachedJson != null) {
        return Right(UserModel.fromJson(cachedJson));
      }
      final userId = await _storage.getUserId() ?? '';
      return Right(
        UserModel(id: userId, fullName: 'مستخدم رفيق', phone: '', email: ''),
      );
    } catch (_) {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, RegisterOtpResponseModel>> register(
    RegisterRequestModel request,
  ) async {
    try {
      final result = await _remote.register(request);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, AuthResponseModel>> verifyRegisterOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    try {
      final result = await _remote.verifyRegisterOtp(
        phoneNumber: phoneNumber,
        otp: otp,
      );
      await _persistSession(result);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, String>> resendRegisterOtp(String phoneNumber) async {
    try {
      final message = await _remote.resendRegisterOtp(phoneNumber);
      return Right(message);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, AuthResponseModel>> login({
    required String phoneOrEmail,
    required String password,
  }) async {
    try {
      final result = await _remote.login(
        phoneOrEmail: phoneOrEmail,
        password: password,
      );
      await _persistSession(result);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, AuthResponseModel>> googleLogin({
    required String idToken,
    String? email,
    String? fullName,
  }) async {
    try {
      final result = await _remote.googleLogin(
        idToken: idToken,
        email: email,
        fullName: fullName,
      );
      await _persistSession(result);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, AuthResponseModel>> appleLogin({
    required String email,
    String? fullName,
  }) async {
    try {
      final result = await _remote.appleLogin(
        email: email,
        fullName: fullName,
      );
      await _persistSession(result);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, ForgotPasswordResponseModel>> forgotPassword(
    String phoneOrEmail,
  ) async {
    try {
      final result = await _remote.forgotPassword(phoneOrEmail);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, VerifyResetOtpResponseModel>> verifyForgotPasswordOtp({
    required String phoneOrEmail,
    required String otp,
  }) async {
    try {
      final result = await _remote.verifyForgotPasswordOtp(
        phoneOrEmail: phoneOrEmail,
        otp: otp,
      );
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, String>> resetPassword({
    required String resetToken,
    required String phoneOrEmail,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final message = await _remote.resetPassword(
        resetToken: resetToken,
        phoneOrEmail: phoneOrEmail,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      return Right(message);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, String>> refreshToken() async {
    try {
      final newToken = await _remote.refreshToken();
      await _storage.saveToken(newToken);
      return Right(newToken);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await _remote.logout();
    } catch (_) {
      // Even if remote token is already expired, clear local session & disconnect socket
    }
    try {
      await _realtimeService.disconnect();
      await _storage.clearAuthSession();
      return const Right(unit);
    } catch (_) {
      return const Left(CacheFailure());
    }
  }

  Future<void> _persistSession(AuthResponseModel auth) async {
    await Future.wait([
      _storage.saveToken(auth.token),
      _storage.saveUserId(auth.userId),
      _storage.saveCachedUserJson(auth.user.toJson()),
    ]);
  }
}
