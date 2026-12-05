import 'dart:io';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/dio_failure_mapper.dart';
import '../models/chat_channel_model.dart';
import '../models/chat_message_model.dart';
import '../models/chat_thread_model.dart';
import '../models/chats_list_response_model.dart';

@lazySingleton
class ProviderChatRemoteDataSource {
  ProviderChatRemoteDataSource(this._dio);

  final Dio _dio;

  Future<ChatsListResponseModel> getChats({
    String? channel,
    bool unreadOnly = false,
  }) async {
    final query = <String, dynamic>{
      if (channel != null && channel.isNotEmpty) 'channel': channel,
      if (unreadOnly) 'unread': 'true',
    };
    final response = await _dio.get<dynamic>(
      ApiEndpoints.chats,
      queryParameters: query,
    );
    final body = _validateEnvelope(response);
    return ChatsListResponseModel.fromEnvelope(body);
  }

  Future<List<ChatChannelModel>> getChannelsSummary() async {
    final response = await _dio.get<dynamic>(ApiEndpoints.chatChannels);
    final body = _validateEnvelope(response);
    final raw = body['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ChatChannelModel.fromJson)
        .toList();
  }

  Future<ChatThreadModel> openChat({
    required String channel,
    int? providerId,
  }) async {
    final payload = <String, dynamic>{
      'channel': channel,
      'provider_id': ?providerId,
    };
    final response = await _dio.post<dynamic>(
      ApiEndpoints.openChat,
      data: payload,
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return ChatThreadModel.fromJson(data);
  }

  Future<List<ChatMessageModel>> getMessages(String chatId) async {
    final response = await _dio.get<dynamic>(
      ApiEndpoints.chatMessages,
      queryParameters: {'chat_id': chatId},
    );
    final body = _validateEnvelope(response);
    final raw = body['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ChatMessageModel.fromJson)
        .toList();
  }

  Future<ChatMessageModel> sendMessage({
    required String chatId,
    String? text,
    File? imageFile,
  }) async {
    final formMap = <String, dynamic>{
      'chat_id': chatId,
      if (text != null && text.trim().isNotEmpty) 'text': text.trim(),
    };

    if (imageFile != null) {
      final fileName = imageFile.path.split(Platform.pathSeparator).last;
      formMap['image'] = await MultipartFile.fromFile(
        imageFile.path,
        filename: fileName,
      );
    }

    final response = await _dio.post<dynamic>(
      ApiEndpoints.sendMessage,
      data: FormData.fromMap(formMap),
    );
    final body = _validateEnvelope(response);
    final data = (body['data'] as Map<String, dynamic>?) ?? const {};
    return ChatMessageModel.fromJson(data);
  }

  Future<void> markChatRead(String chatId) async {
    final response = await _dio.post<dynamic>(
      ApiEndpoints.markChatRead,
      data: {'chat_id': chatId},
    );
    _validateEnvelope(response);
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
