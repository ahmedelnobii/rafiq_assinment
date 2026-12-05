import 'package:dartz/dartz.dart';

import '../../../../core/error/failure.dart';
import '../models/ai_models.dart';

abstract class AiChatRepository {
  Future<Either<Failure, AiReplyModel>> sendMessage({
    required String message,
    String? sessionId,
    String lang = 'ar',
  });

  Future<Either<Failure, AiHistoryModel?>> loadSavedHistory();

  Future<Either<Failure, Unit>> clearHistory();

  Future<Either<Failure, List<KnowledgeBaseItemModel>>> searchKnowledgeBase({
    String? query,
    String? category,
  });
}
