import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/dio_failure_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../datasources/ai_chat_remote_datasource.dart';
import '../models/ai_models.dart';
import 'ai_chat_repository.dart';

@LazySingleton(as: AiChatRepository)
class AiChatRepositoryImpl implements AiChatRepository {
  AiChatRepositoryImpl(this._remote, this._storage);

  final AiChatRemoteDataSource _remote;
  final SecureStorageService _storage;

  @override
  Future<Either<Failure, AiReplyModel>> sendMessage({
    required String message,
    String? sessionId,
    String lang = 'ar',
  }) async {
    try {
      final activeSession = sessionId ?? await _storage.getAiSessionId();
      final reply = await _remote.sendMessage(
        message: message,
        sessionId: activeSession,
        lang: lang,
      );
      if (reply.sessionId.isNotEmpty) {
        await _storage.saveAiSessionId(reply.sessionId);
      }
      return Right(reply);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, AiHistoryModel?>> loadSavedHistory() async {
    try {
      var sessionId = await _storage.getAiSessionId();
      if (sessionId == null || sessionId.isEmpty) {
        final userId = await _storage.getUserId();
        if (userId != null && userId.isNotEmpty) {
          sessionId = 'user_$userId';
        }
      }
      if (sessionId == null || sessionId.isEmpty) {
        return const Right(null);
      }
      final history = await _remote.getHistory(sessionId);
      if (history.messages.isNotEmpty && history.sessionId.isNotEmpty) {
        await _storage.saveAiSessionId(history.sessionId);
      }
      return Right(history);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> clearHistory() async {
    try {
      var sessionId = await _storage.getAiSessionId();
      if (sessionId == null || sessionId.isEmpty) {
        final userId = await _storage.getUserId();
        if (userId != null && userId.isNotEmpty) {
          sessionId = 'user_$userId';
        }
      }
      if (sessionId != null && sessionId.isNotEmpty) {
        await _remote.clearHistory(sessionId);
      }
      await _storage.clearAiSessionId();
      return const Right(unit);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, List<KnowledgeBaseItemModel>>> searchKnowledgeBase({
    String? query,
    String? category,
  }) async {
    try {
      final items = await _remote.searchKnowledgeBase(
        query: query,
        category: category,
      );
      return Right(items);
    } catch (e) {
      return Left(DioFailureMapper.map(e));
    }
  }
}
