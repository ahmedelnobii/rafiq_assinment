import 'package:equatable/equatable.dart';

class RegisterRequestModel extends Equatable {
  const RegisterRequestModel({
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.password,
    required this.location,
    required this.gender,
    required this.dateOfBirth,
    required this.nationality,
  });

  final String fullName;
  final String phoneNumber;
  final String email;
  final String password;
  final String location;
  final String gender;
  final String dateOfBirth;
  final String nationality;

  Map<String, dynamic> toJson() => {
        'full_name': fullName.trim(),
        'phone_number': phoneNumber.trim(),
        'email': email.trim(),
        'password': password,
        'location': location.trim(),
        'gender': gender,
        'date_of_birth': dateOfBirth,
        'nationality': nationality.trim(),
      };

  @override
  List<Object?> get props => [
        fullName,
        phoneNumber,
        email,
        password,
        location,
        gender,
        dateOfBirth,
        nationality,
      ];
}

class RegisterOtpResponseModel extends Equatable {
  const RegisterOtpResponseModel({
    required this.phoneNumber,
    required this.expiresInSeconds,
    required this.requiresOtp,
    required this.message,
  });

  factory RegisterOtpResponseModel.fromJson(
    Map<String, dynamic> data, {
    required String message,
  }) {
    return RegisterOtpResponseModel(
      phoneNumber: (data['phone_number'] ?? '').toString(),
      expiresInSeconds: data['expires_in_seconds'] is int
          ? data['expires_in_seconds'] as int
          : int.tryParse((data['expires_in_seconds'] ?? '1200').toString()) ??
              1200,
      requiresOtp: data['requires_otp'] == true,
      message: message,
    );
  }

  final String phoneNumber;
  final int expiresInSeconds;
  final bool requiresOtp;
  final String message;

  @override
  List<Object?> get props => [phoneNumber, expiresInSeconds, requiresOtp, message];
}

class ForgotPasswordResponseModel extends Equatable {
  const ForgotPasswordResponseModel({
    required this.expiresInSeconds,
    required this.channel,
    required this.message,
  });

  factory ForgotPasswordResponseModel.fromJson(
    Map<String, dynamic> data, {
    required String message,
  }) {
    return ForgotPasswordResponseModel(
      expiresInSeconds: data['expires_in_seconds'] is int
          ? data['expires_in_seconds'] as int
          : int.tryParse((data['expires_in_seconds'] ?? '1200').toString()) ??
              1200,
      channel: (data['channel'] ?? 'email').toString(),
      message: message,
    );
  }

  final int expiresInSeconds;
  final String channel;
  final String message;

  @override
  List<Object?> get props => [expiresInSeconds, channel, message];
}

class VerifyResetOtpResponseModel extends Equatable {
  const VerifyResetOtpResponseModel({
    required this.resetToken,
    required this.message,
  });

  factory VerifyResetOtpResponseModel.fromJson(
    Map<String, dynamic> data, {
    required String message,
  }) {
    return VerifyResetOtpResponseModel(
      resetToken: (data['reset_token'] ?? '').toString(),
      message: message,
    );
  }

  final String resetToken;
  final String message;

  @override
  List<Object?> get props => [resetToken, message];
}
