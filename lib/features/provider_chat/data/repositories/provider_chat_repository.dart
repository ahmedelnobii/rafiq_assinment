import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failure.dart';
import '../models/chat_channel_model.dart';
import '../models/chat_message_model.dart';
import '../models/chat_thread_model.dart';
import '../models/chats_list_response_model.dart';

abstract class ProviderChatRepository {
  Future<Either<Failure, ChatsListResponseModel>> getChats({
    String? channel,
    bool unreadOnly = false,
  });

  Future<Either<Failure, List<ChatChannelModel>>> getChannelsSummary();

  Future<Either<Failure, ChatThreadModel>> openChat({
    required String channel,
    int? providerId,
  });

  Future<Either<Failure, List<ChatMessageModel>>> getMessages(String chatId);

  Future<Either<Failure, ChatMessageModel>> sendMessage({
    required String chatId,
    String? text,
    File? imageFile,
  });

  Future<Either<Failure, Unit>> markChatRead(String chatId);
}
