import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../constants/api_endpoints.dart';
import '../../storage/secure_storage_service.dart';

@lazySingleton
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage);

  final SecureStorageService _storage;

  final _sessionExpiredController = StreamController<void>.broadcast();
  Stream<void> get onSessionExpired => _sessionExpiredController.stream;

  final _tokenRefreshedController = StreamController<String>.broadcast();
  Stream<String> get onTokenRefreshed => _tokenRefreshedController.stream;

  Completer<String?>? _refreshCompleter;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final lang = await _storage.getAppLang();
    options.headers.putIfAbsent('Accept', () => 'application/json');
    options.headers.putIfAbsent('app-lang', () => lang);

    final skipAuth = options.extra['noAuth'] == true;
    if (!skipAuth) {
      final token = await _storage.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;
    final skipAuth = options.extra['noAuth'] == true;
    final alreadyRetried = options.extra['_retried'] == true;
    final isAuthEndpoint = options.path.contains(ApiEndpoints.login) ||
        options.path.contains(ApiEndpoints.refreshToken) ||
        options.path.contains(ApiEndpoints.logout);

    if (statusCode == 401 && !skipAuth && !alreadyRetried && !isAuthEndpoint) {
      final sentAuth = options.headers['Authorization']?.toString() ?? '';
      final sentToken = sentAuth.startsWith('Bearer ')
          ? sentAuth.substring(7).trim()
          : '';
      final storedToken = await _storage.getToken();

      // If another in-flight request already rotated the token, reuse it
      // directly instead of triggering another refresh.
      final String? tokenToUse =
          (storedToken != null &&
                  storedToken.isNotEmpty &&
                  storedToken != sentToken)
              ? storedToken
              : await refreshTokenSafely();

      if (tokenToUse != null && tokenToUse.isNotEmpty) {
        try {
          options.headers['Authorization'] = 'Bearer $tokenToUse';
          options.extra['_retried'] = true;

          // Clone FormData so multipart uploads (e.g. chat images) can be retried
          if (options.data is FormData) {
            options.data = (options.data as FormData).clone();
          }

          final retryDio = Dio(
            BaseOptions(
              baseUrl: ApiEndpoints.baseUrl,
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );
          final response = await retryDio.fetch<dynamic>(options);
          return handler.resolve(response);
        } on DioException catch (retryError) {
          return handler.reject(retryError);
        } catch (_) {
          // Fall through to original error
        }
      } else {
        await _handleUnrecoverableExpiration();
      }
    }

    handler.next(err);
  }

  /// Single-flight token refresh: concurrent 401 responses share one refresh call.
  Future<String?> refreshTokenSafely() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<String?>();
    try {
      final currentToken = await _storage.getToken();
      if (currentToken == null || currentToken.isEmpty) {
        _refreshCompleter!.complete(null);
        return null;
      }

      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiEndpoints.baseUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $currentToken',
          },
        ),
      );

      final response = await refreshDio.post<dynamic>(
        ApiEndpoints.refreshToken,
        data: const <String, dynamic>{},
      );

      final body = response.data;
      if (body is Map<String, dynamic> && body['success'] == true) {
        final data = body['data'];
        if (data is Map<String, dynamic> && data['token'] is String) {
          final freshToken = data['token'] as String;
          await _storage.saveToken(freshToken);
          if (!_tokenRefreshedController.isClosed) {
            _tokenRefreshedController.add(freshToken);
          }
          _refreshCompleter!.complete(freshToken);
          return freshToken;
        }
      }

      _refreshCompleter!.complete(null);
      return null;
    } catch (_) {
      if (!_refreshCompleter!.isCompleted) {
        _refreshCompleter!.complete(null);
      }
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _handleUnrecoverableExpiration() async {
    await _storage.clearAuthSession();
    if (!_sessionExpiredController.isClosed) {
      _sessionExpiredController.add(null);
    }
  }
}
