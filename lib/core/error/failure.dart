import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  List<Object?> get props => [message, statusCode];
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.statusCode});
}

final class ValidationFailure extends Failure {
  const ValidationFailure(
    super.message, {
    this.fieldErrors = const {},
    super.statusCode = 422,
  });

  final Map<String, List<String>> fieldErrors;

  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  String get detailedMessage {
    if (fieldErrors.isEmpty) return message;
    final all = fieldErrors.values.expand((e) => e).where((e) => e.isNotEmpty);
    if (all.isEmpty) return message;
    return all.join('\n');
  }

  @override
  List<Object?> get props => [message, statusCode, fieldErrors];
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً',
  ]) : super(statusCode: 401);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'تعذر الاتصال بالإنترنت، يرجى التحقق من الشبكة والمحاولة مرة أخرى',
  ]);
}

final class CacheFailure extends Failure {
  const CacheFailure([
    super.message = 'حدث خطأ أثناء الوصول للبيانات المحفوظة محلياً',
  ]);
}

final class RealtimeFailure extends Failure {
  const RealtimeFailure([
    super.message = 'تعذر الاتصال بخدمة المحادثة الفورية',
  ]);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([
    super.message = 'حدث خطأ غير متوقع، يرجى المحاولة مرة أخرى',
  ]);
}
