import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/dio_failure_mapper.dart';
import '../models/auth_request_models.dart';
import '../models/auth_response_model.dart';

@lazySingleton
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  static final Options _noAuthOptions = Options(
    extra: const {'noAuth': true},
  );

  Future<RegisterOtpResponseModel> register(RegisterRequestModel request) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.register,
      data: request.toJson(),
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return RegisterOtpResponseModel.fromJson(
      data,
      message: (body['message'] ?? '').toString(),
    );
  }

  Future<AuthResponseModel> verifyRegisterOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.verifyRegisterOtp,
      data: {
        'phone_number': phoneNumber.trim(),
        'otp': otp.trim(),
      },
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return AuthResponseModel.fromJson(
      data,
      message: body['message']?.toString(),
    );
  }

  Future<String> resendRegisterOtp(String phoneNumber) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.resendRegisterOtp,
      data: {'phone_number': phoneNumber.trim()},
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    return (body['message'] ?? 'تم إعادة إرسال رمز التحقق بنجاح').toString();
  }

  Future<AuthResponseModel> login({
    required String phoneOrEmail,
    required String password,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.login,
      data: {
        'phone_or_email': phoneOrEmail.trim(),
        'password': password,
      },
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return AuthResponseModel.fromJson(
      data,
      message: body['message']?.toString(),
    );
  }

  Future<AuthResponseModel> googleLogin({
    required String idToken,
    String? email,
    String? fullName,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.googleLogin,
      data: {
        'id_token': idToken,
        if (email != null && email.isNotEmpty) 'email': email,
        if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
      },
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return AuthResponseModel.fromJson(
      data,
      message: body['message']?.toString(),
    );
  }

  Future<AuthResponseModel> appleLogin({
    required String email,
    String? fullName,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.appleLogin,
      data: {
        'email': email.trim(),
        if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
        'provider': 'apple',
      },
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return AuthResponseModel.fromJson(
      data,
      message: body['message']?.toString(),
    );
  }

  Future<ForgotPasswordResponseModel> forgotPassword(String phoneOrEmail) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.forgotPassword,
      data: {'phone_or_email': phoneOrEmail.trim()},
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return ForgotPasswordResponseModel.fromJson(
      data,
      message: (body['message'] ?? '').toString(),
    );
  }

  Future<VerifyResetOtpResponseModel> verifyForgotPasswordOtp({
    required String phoneOrEmail,
    required String otp,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.verifyOtp,
      data: {
        'phone_or_email': phoneOrEmail.trim(),
        'otp': otp.trim(),
      },
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return VerifyResetOtpResponseModel.fromJson(
      data,
      message: (body['message'] ?? '').toString(),
    );
  }

  Future<String> resetPassword({
    required String resetToken,
    required String phoneOrEmail,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.resetPassword,
      data: {
        'reset_token': resetToken,
        'phone_or_email': phoneOrEmail.trim(),
        'new_password': newPassword,
        'new_password_confirmation': confirmPassword,
      },
      options: _noAuthOptions,
    );
    final body = _validateEnvelope(response);
    return (body['message'] ?? 'تم تغيير كلمة المرور بنجاح').toString();
  }

  Future<void> logout() async {
    await _dio.post<dynamic>(
      ApiEndpoints.logout,
      data: const <String, dynamic>{},
    );
  }

  Future<String> refreshToken() async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.refreshToken,
      data: const <String, dynamic>{},
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    final token = (data['token'] ?? '').toString();
    if (token.isEmpty) {
      throw DioFailureMapper.fromEnvelope(
        body,
        statusCode: response.statusCode,
      );
    }
    return token;
  }

  Map<String, dynamic> _validateEnvelope(Response<dynamic> response) {
    final raw = response.data;
    if (raw is! Map<String, dynamic>) {
      throw DioFailureMapper.fromEnvelope(
        const {'message': 'استجابة غير صالحة من الخادم'},
        statusCode: response.statusCode,
      );
    }
    if (raw['success'] == false) {
      throw DioFailureMapper.fromEnvelope(
        raw,
        statusCode: response.statusCode,
      );
    }
    return raw;
  }
}
