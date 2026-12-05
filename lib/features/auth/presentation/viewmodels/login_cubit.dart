import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../data/models/auth_response_model.dart';
import '../../data/repositories/auth_repository.dart';

enum LoginStatus { initial, loading, success, failure }

class LoginState extends Equatable {
  const LoginState({
    this.status = LoginStatus.initial,
    this.authResponse,
    this.errorMessage,
    this.obscurePassword = true,
  });

  final LoginStatus status;
  final AuthResponseModel? authResponse;
  final String? errorMessage;
  final bool obscurePassword;

  LoginState copyWith({
    LoginStatus? status,
    AuthResponseModel? authResponse,
    String? errorMessage,
    bool? obscurePassword,
    bool clearError = false,
  }) {
    return LoginState(
      status: status ?? this.status,
      authResponse: authResponse ?? this.authResponse,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      obscurePassword: obscurePassword ?? this.obscurePassword,
    );
  }

  @override
  List<Object?> get props => [status, authResponse, errorMessage, obscurePassword];
}

@injectable
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._authRepository) : super(const LoginState());

  final AuthRepository _authRepository;

  void togglePasswordVisibility() {
    emit(state.copyWith(obscurePassword: !state.obscurePassword));
  }

  Future<void> login({
    required String phoneOrEmail,
    required String password,
  }) async {
    emit(state.copyWith(status: LoginStatus.loading, clearError: true));
    final result = await _authRepository.login(
      phoneOrEmail: phoneOrEmail,
      password: password,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: LoginStatus.failure,
          errorMessage: failure is ValidationFailure
              ? failure.detailedMessage
              : failure.message,
        ),
      ),
      (auth) => emit(
        state.copyWith(
          status: LoginStatus.success,
          authResponse: auth,
        ),
      ),
    );
  }

  Future<void> appleLogin({
    required String email,
    String? fullName,
  }) async {
    emit(state.copyWith(status: LoginStatus.loading, clearError: true));
    final result = await _authRepository.appleLogin(
      email: email,
      fullName: fullName,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: LoginStatus.failure,
          errorMessage: failure is ValidationFailure
              ? failure.detailedMessage
              : failure.message,
        ),
      ),
      (auth) => emit(
        state.copyWith(
          status: LoginStatus.success,
          authResponse: auth,
        ),
      ),
    );
  }
}
