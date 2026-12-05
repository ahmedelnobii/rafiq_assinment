import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../data/repositories/auth_repository.dart';

enum ForgotPasswordStatus { initial, loading, otpSent, passwordReset, failure }

class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({
    this.status = ForgotPasswordStatus.initial,
    this.message,
    this.errorMessage,
  });

  final ForgotPasswordStatus status;
  final String? message;
  final String? errorMessage;

  ForgotPasswordState copyWith({
    ForgotPasswordStatus? status,
    String? message,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return ForgotPasswordState(
      status: status ?? this.status,
      message: clearMessages ? null : (message ?? this.message),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, message, errorMessage];
}

@injectable
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit(this._authRepository)
      : super(const ForgotPasswordState());

  final AuthRepository _authRepository;

  Future<void> requestOtp(String phoneOrEmail) async {
    emit(
      state.copyWith(status: ForgotPasswordStatus.loading, clearMessages: true),
    );
    final result = await _authRepository.forgotPassword(phoneOrEmail);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.failure,
          errorMessage: failure is ValidationFailure
              ? failure.detailedMessage
              : failure.message,
        ),
      ),
      (resp) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.otpSent,
          message: resp.message,
        ),
      ),
    );
  }

  Future<void> resetPassword({
    required String resetToken,
    required String phoneOrEmail,
    required String newPassword,
    required String confirmPassword,
  }) async {
    emit(
      state.copyWith(status: ForgotPasswordStatus.loading, clearMessages: true),
    );
    final result = await _authRepository.resetPassword(
      resetToken: resetToken,
      phoneOrEmail: phoneOrEmail,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.failure,
          errorMessage: failure is ValidationFailure
              ? failure.detailedMessage
              : failure.message,
        ),
      ),
      (msg) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.passwordReset,
          message: msg,
        ),
      ),
    );
  }
}
