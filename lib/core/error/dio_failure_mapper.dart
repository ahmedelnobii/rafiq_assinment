import 'dart:io';

import 'package:dio/dio.dart';

import 'failure.dart';

abstract final class DioFailureMapper {
  static Failure map(Object error) {
    if (error is Failure) return error;

    if (error is DioException) {
      return _fromDioException(error);
    }

    if (error is SocketException) {
      return const NetworkFailure();
    }

    return const UnknownFailure();
  }

  static Failure fromEnvelope(Map<String, dynamic> body, {int? statusCode}) {
    final message = _extractMessage(body) ?? 'فشلت العملية، يرجى المحاولة لاحقاً';
    final errors = _extractFieldErrors(body['errors']);

    if (statusCode == 401) {
      return UnauthorizedFailure(message);
    }
    if (statusCode == 422 || errors.isNotEmpty) {
      return ValidationFailure(
        message,
        fieldErrors: errors,
        statusCode: statusCode ?? 422,
      );
    }
    return ServerFailure(message, statusCode: statusCode);
  }

  static Failure _fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const NetworkFailure(
          'انتهت مهلة الاتصال بالخادم، يرجى المحاولة مرة أخرى',
        );
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.cancel:
        return const UnknownFailure('تم إلغاء الطلب');
      case DioExceptionType.badCertificate:
        return const NetworkFailure('خطأ في شهادة الأمان الخاصة بالاتصال');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;
        if (data is Map<String, dynamic>) {
          return fromEnvelope(data, statusCode: statusCode);
        }
        if (statusCode == 401) {
          return const UnauthorizedFailure();
        }
        if (statusCode == 404) {
          return const ServerFailure(
            'المورد المطلوب غير موجود',
            statusCode: 404,
          );
        }
        if (statusCode != null && statusCode >= 500) {
          return ServerFailure(
            'حدث خطأ في الخادم، يرجى المحاولة لاحقاً',
            statusCode: statusCode,
          );
        }
        return ServerFailure(
          'حدث خطأ في الاتصال بالخادم (${statusCode ?? 'غير معروف'})',
          statusCode: statusCode,
        );
      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return const NetworkFailure();
        }
        return const UnknownFailure();
    }
  }

  static String? _extractMessage(Map<String, dynamic> body) {
    final msg = body['message'];
    if (msg is String && msg.trim().isNotEmpty) {
      return msg.trim();
    }
    return null;
  }

  static Map<String, List<String>> _extractFieldErrors(dynamic rawErrors) {
    if (rawErrors is! Map) return const {};
    final result = <String, List<String>>{};
    rawErrors.forEach((key, value) {
      if (value is List) {
        result[key.toString()] = value.map((e) => e.toString()).toList();
      } else if (value is String) {
        result[key.toString()] = [value];
      }
    });
    return result;
  }
}
