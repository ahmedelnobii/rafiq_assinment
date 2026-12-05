import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/dio_failure_mapper.dart';
import '../../../../core/error/failure.dart';
import '../datasources/provider_chat_remote_datasource.dart';
import '../models/chat_channel_model.dart';
import '../models/chat_message_model.dart';
import '../models/chat_thread_model.dart';
import '../models/chats_list_response_model.dart';
import 'provider_chat_repository.dart';

@LazySingleton(as: ProviderChatRepository)
class ProviderChatRepositoryImpl implements ProviderChatRepository {
  ProviderChatRepositoryImpl(this._remote);

  final ProviderChatRemoteDataSource _remote;

  @override
  Future<Either<Failure, ChatsListResponseModel>> getChats({
    String? channel,
    bool unreadOnly = false,
  }) async {
    try {
      final result = await _remote.getChats(
        channel: channel,
        unreadOnly: unreadOnly,
      );
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, List<ChatChannelModel>>> getChannelsSummary() async {
    try {
      final result = await _remote.getChannelsSummary();
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, ChatThreadModel>> openChat({
    required String channel,
    int? providerId,
  }) async {
    try {
      final result = await _remote.openChat(
        channel: channel,
        providerId: providerId,
      );
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessageModel>>> getMessages(
    String chatId,
  ) async {
    try {
      final result = await _remote.getMessages(chatId);
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, ChatMessageModel>> sendMessage({
    required String chatId,
    String? text,
    File? imageFile,
  }) async {
    if ((text == null || text.trim().isEmpty) && imageFile == null) {
      return const Left(
        ValidationFailure('يرجى كتابة رسالة أو إرفاق صورة قبل الإرسال'),
      );
    }
    try {
      final result = await _remote.sendMessage(
        chatId: chatId,
        text: text,
        imageFile: imageFile,
      );
      return Right(result);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> markChatRead(String chatId) async {
    try {
      await _remote.markChatRead(chatId);
      return const Right(unit);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }
}
