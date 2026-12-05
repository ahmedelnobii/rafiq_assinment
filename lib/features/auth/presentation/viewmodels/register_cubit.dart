import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../data/models/auth_request_models.dart';
import '../../data/repositories/auth_repository.dart';

enum RegisterStatus { initial, loading, otpSent, failure }

class RegisterState extends Equatable {
  const RegisterState({
    this.status = RegisterStatus.initial,
    this.otpResponse,
    this.errorMessage,
    this.gender = 'male',
    this.obscurePassword = true,
  });

  final RegisterStatus status;
  final RegisterOtpResponseModel? otpResponse;
  final String? errorMessage;
  final String gender;
  final bool obscurePassword;

  RegisterState copyWith({
    RegisterStatus? status,
    RegisterOtpResponseModel? otpResponse,
    String? errorMessage,
    String? gender,
    bool? obscurePassword,
    bool clearError = false,
  }) {
    return RegisterState(
      status: status ?? this.status,
      otpResponse: otpResponse ?? this.otpResponse,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      gender: gender ?? this.gender,
      obscurePassword: obscurePassword ?? this.obscurePassword,
    );
  }

  @override
  List<Object?> get props => [
        status,
        otpResponse,
        errorMessage,
        gender,
        obscurePassword,
      ];
}

@injectable
class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._authRepository) : super(const RegisterState());

  final AuthRepository _authRepository;

  void selectGender(String gender) {
    emit(state.copyWith(gender: gender));
  }

  void togglePasswordVisibility() {
    emit(state.copyWith(obscurePassword: !state.obscurePassword));
  }

  void resetStatus() {
    emit(state.copyWith(status: RegisterStatus.initial, clearError: true));
  }

  Future<void> register(RegisterRequestModel request) async {
    emit(state.copyWith(status: RegisterStatus.loading, clearError: true));
    final result = await _authRepository.register(request);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: RegisterStatus.failure,
          errorMessage: failure is ValidationFailure
              ? failure.detailedMessage
              : failure.message,
        ),
      ),
      (otpResponse) => emit(
        state.copyWith(
          status: RegisterStatus.otpSent,
          otpResponse: otpResponse,
        ),
      ),
    );
  }
}
