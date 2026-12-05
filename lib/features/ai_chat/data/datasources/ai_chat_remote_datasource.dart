import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/dio_failure_mapper.dart';
import '../models/ai_models.dart';

@lazySingleton
class AiChatRemoteDataSource {
  AiChatRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AiReplyModel> sendMessage({
    required String message,
    String? sessionId,
    String lang = 'ar',
  }) async {
    final payload = <String, dynamic>{
      'message': message.trim(),
      'lang': lang,
      if (sessionId != null && sessionId.isNotEmpty) 'session_id': sessionId,
    };

    final response = await _dio.post<dynamic>(
      ApiEndpoints.aiChat,
      data: payload,
      options: Options(headers: {'app-lang': lang}),
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return AiReplyModel.fromJson(data);
  }

  Future<AiHistoryModel> getHistory(String sessionId) async {
    final response = await _dio.get<dynamic>(
      ApiEndpoints.aiHistory,
      queryParameters: {'session_id': sessionId},
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return AiHistoryModel.fromJson(data);
  }

  Future<void> clearHistory(String sessionId) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.aiClear,
      data: {'session_id': sessionId},
    );
    _validateEnvelope(response);
  }

  Future<List<KnowledgeBaseItemModel>> searchKnowledgeBase({
    String? query,
    String? category,
  }) async {
    final params = <String, dynamic>{
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (category != null && category.trim().isNotEmpty) 'category': category,
    };
    final response = await _dio.get<dynamic>(
      ApiEndpoints.aiKnowledgeBase,
      queryParameters: params,
      options: Options(extra: const {'noAuth': true}),
    );
    final body = _validateEnvelope(response);
    final raw = body['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(KnowledgeBaseItemModel.fromJson)
        .toList();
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
