import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../data/models/auth_response_model.dart';
import '../../data/repositories/auth_repository.dart';

enum OtpFlowType { register, forgotPassword }

enum OtpStatus { initial, verifying, resending, verified, failure }

class OtpState extends Equatable {
  const OtpState({
    this.status = OtpStatus.initial,
    this.authResponse,
    this.resetToken,
    this.infoMessage,
    this.errorMessage,
    this.secondsRemaining = 60,
  });

  final OtpStatus status;
  final AuthResponseModel? authResponse;
  final String? resetToken;
  final String? infoMessage;
  final String? errorMessage;
  final int secondsRemaining;

  bool get canResend => secondsRemaining == 0 && status != OtpStatus.resending;

  OtpState copyWith({
    OtpStatus? status,
    AuthResponseModel? authResponse,
    String? resetToken,
    String? infoMessage,
    String? errorMessage,
    int? secondsRemaining,
    bool clearMessages = false,
  }) {
    return OtpState(
      status: status ?? this.status,
      authResponse: authResponse ?? this.authResponse,
      resetToken: resetToken ?? this.resetToken,
      infoMessage: clearMessages ? null : (infoMessage ?? this.infoMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
    );
  }

  @override
  List<Object?> get props => [
        status,
        authResponse,
        resetToken,
        infoMessage,
        errorMessage,
        secondsRemaining,
      ];
}

@injectable
class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._authRepository) : super(const OtpState()) {
    startCountdown();
  }

  final AuthRepository _authRepository;
  Timer? _timer;

  void startCountdown([int seconds = 60]) {
    _timer?.cancel();
    emit(state.copyWith(secondsRemaining: seconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.secondsRemaining <= 1) {
        timer.cancel();
        emit(state.copyWith(secondsRemaining: 0, clearMessages: true));
      } else {
        emit(
          state.copyWith(
            secondsRemaining: state.secondsRemaining - 1,
            clearMessages: true,
          ),
        );
      }
    });
  }

  void clearMessages() {
    if (state.infoMessage != null || state.errorMessage != null) {
      emit(state.copyWith(clearMessages: true));
    }
  }

  Future<void> verify({
    required OtpFlowType flowType,
    required String identifier,
    required String otp,
  }) async {
    emit(state.copyWith(status: OtpStatus.verifying, clearMessages: true));

    if (flowType == OtpFlowType.register) {
      final result = await _authRepository.verifyRegisterOtp(
        phoneNumber: identifier,
        otp: otp,
      );
      result.fold(
        (failure) => emit(
          state.copyWith(
            status: OtpStatus.failure,
            errorMessage: failure is ValidationFailure
                ? failure.detailedMessage
                : failure.message,
          ),
        ),
        (auth) {
          _timer?.cancel();
          emit(
            state.copyWith(
              status: OtpStatus.verified,
              authResponse: auth,
              infoMessage: auth.message,
            ),
          );
        },
      );
    } else {
      final result = await _authRepository.verifyForgotPasswordOtp(
        phoneOrEmail: identifier,
        otp: otp,
      );
      result.fold(
        (failure) => emit(
          state.copyWith(
            status: OtpStatus.failure,
            errorMessage: failure is ValidationFailure
                ? failure.detailedMessage
                : failure.message,
          ),
        ),
        (verifyResp) {
          _timer?.cancel();
          emit(
            state.copyWith(
              status: OtpStatus.verified,
              resetToken: verifyResp.resetToken,
              infoMessage: verifyResp.message,
            ),
          );
        },
      );
    }
  }

  Future<void> resend({
    required OtpFlowType flowType,
    required String identifier,
  }) async {
    if (!state.canResend) return;
    emit(state.copyWith(status: OtpStatus.resending, clearMessages: true));

    if (flowType == OtpFlowType.register) {
      final result = await _authRepository.resendRegisterOtp(identifier);
      result.fold(
        (failure) => emit(
          state.copyWith(
            status: OtpStatus.failure,
            errorMessage: failure.message,
          ),
        ),
        (msg) {
          emit(state.copyWith(status: OtpStatus.initial, infoMessage: msg));
          startCountdown();
        },
      );
    } else {
      final result = await _authRepository.forgotPassword(identifier);
      result.fold(
        (failure) => emit(
          state.copyWith(
            status: OtpStatus.failure,
            errorMessage: failure.message,
          ),
        ),
        (resp) {
          emit(
            state.copyWith(status: OtpStatus.initial, infoMessage: resp.message),
          );
          startCountdown();
        },
      );
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
