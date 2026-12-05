import 'package:dartz/dartz.dart';

import '../../../../core/error/failure.dart';
import '../models/auth_request_models.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserModel?>> getCachedSession();

  Future<Either<Failure, RegisterOtpResponseModel>> register(
    RegisterRequestModel request,
  );

  Future<Either<Failure, AuthResponseModel>> verifyRegisterOtp({
    required String phoneNumber,
    required String otp,
  });

  Future<Either<Failure, String>> resendRegisterOtp(String phoneNumber);

  Future<Either<Failure, AuthResponseModel>> login({
    required String phoneOrEmail,
    required String password,
  });

  Future<Either<Failure, AuthResponseModel>> googleLogin({
    required String idToken,
    String? email,
    String? fullName,
  });

  Future<Either<Failure, AuthResponseModel>> appleLogin({
    required String email,
    String? fullName,
  });

  Future<Either<Failure, ForgotPasswordResponseModel>> forgotPassword(
    String phoneOrEmail,
  );

  Future<Either<Failure, VerifyResetOtpResponseModel>> verifyForgotPasswordOtp({
    required String phoneOrEmail,
    required String otp,
  });

  Future<Either<Failure, String>> resetPassword({
    required String resetToken,
    required String phoneOrEmail,
    required String newPassword,
    required String confirmPassword,
  });

  Future<Either<Failure, String>> refreshToken();

  Future<Either<Failure, Unit>> logout();
}
