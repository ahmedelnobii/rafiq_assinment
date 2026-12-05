import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/realtime/pusher_realtime_service.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthSessionStatus { unknown, authenticated, unauthenticated }

class AuthSessionState extends Equatable {
  const AuthSessionState({
    this.status = AuthSessionStatus.unknown,
    this.user,
    this.isLoggingOut = false,
    this.errorMessage,
  });

  final AuthSessionStatus status;
  final UserModel? user;
  final bool isLoggingOut;
  final String? errorMessage;

  bool get isAuthenticated => status == AuthSessionStatus.authenticated;

  AuthSessionState copyWith({
    AuthSessionStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isLoggingOut,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isLoggingOut: isLoggingOut ?? this.isLoggingOut,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, user, isLoggingOut, errorMessage];
}

@lazySingleton
class AuthSessionCubit extends Cubit<AuthSessionState> {
  AuthSessionCubit(
    this._authRepository,
    this._authInterceptor,
    this._realtimeService,
  ) : super(const AuthSessionState()) {
    _expiredSub = _authInterceptor.onSessionExpired.listen((_) async {
      await _realtimeService.disconnect();
      emit(
        const AuthSessionState(
          status: AuthSessionStatus.unauthenticated,
          errorMessage: 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً',
        ),
      );
    });
  }

  final AuthRepository _authRepository;
  final AuthInterceptor _authInterceptor;
  final PusherRealtimeService _realtimeService;
  StreamSubscription<void>? _expiredSub;

  Future<void> checkSession() async {
    final result = await _authRepository.getCachedSession();
    result.fold(
      (_) => emit(
        const AuthSessionState(status: AuthSessionStatus.unauthenticated),
      ),
      (user) {
        if (user != null) {
          emit(
            AuthSessionState(
              status: AuthSessionStatus.authenticated,
              user: user,
            ),
          );
          // Proactive silent refresh while the token is still valid so active
          // users don't hit unexpected expiration mid-session.
          unawaited(_authInterceptor.refreshTokenSafely());
        } else {
          emit(
            const AuthSessionState(status: AuthSessionStatus.unauthenticated),
          );
        }
      },
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  void setAuthenticated(UserModel user) {
    emit(
      AuthSessionState(
        status: AuthSessionStatus.authenticated,
        user: user,
      ),
    );
  }

  Future<void> logout() async {
    emit(state.copyWith(isLoggingOut: true, clearError: true));
    final result = await _authRepository.logout();
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoggingOut: false,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(
        const AuthSessionState(status: AuthSessionStatus.unauthenticated),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _expiredSub?.cancel();
    return super.close();
  }
}
