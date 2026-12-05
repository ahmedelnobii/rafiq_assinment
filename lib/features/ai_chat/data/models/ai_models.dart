import 'package:equatable/equatable.dart';

class AiReplyModel extends Equatable {
  const AiReplyModel({
    required this.reply,
    required this.intentGroup,
    required this.sessionId,
    required this.conversationId,
    required this.locale,
    required this.suggestedActions,
  });

  factory AiReplyModel.fromJson(Map<String, dynamic> json) {
    final rawActions = json['suggested_actions'];
    final actions = rawActions is List
        ? rawActions.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];

    return AiReplyModel(
      reply: (json['reply'] ?? '').toString(),
      intentGroup: (json['intent_group'] ?? 'General').toString(),
      sessionId: (json['session_id'] ?? '').toString(),
      conversationId: json['conversation_id'] is int
          ? json['conversation_id'] as int
          : int.tryParse((json['conversation_id'] ?? '0').toString()) ?? 0,
      locale: (json['locale'] ?? 'ar').toString(),
      suggestedActions: actions,
    );
  }

  final String reply;
  final String intentGroup;
  final String sessionId;
  final int conversationId;
  final String locale;
  final List<String> suggestedActions;

  @override
  List<Object?> get props => [
        reply,
        intentGroup,
        sessionId,
        conversationId,
        locale,
        suggestedActions,
      ];
}

class AiMessageModel extends Equatable {
  const AiMessageModel({
    required this.id,
    required this.role,
    required this.content,
    this.intentGroup,
    this.createdAt,
  });

  factory AiMessageModel.fromJson(Map<String, dynamic> json) {
    return AiMessageModel(
      id: (json['id'] ?? '').toString(),
      role: (json['role'] ?? 'assistant').toString(),
      content: (json['content'] ?? '').toString(),
      intentGroup: json['intent_group']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  final String id;
  final String role;
  final String content;
  final String? intentGroup;
  final String? createdAt;

  bool get isUser => role.toLowerCase() == 'user';

  @override
  List<Object?> get props => [id, role, content, intentGroup, createdAt];
}

class AiHistoryModel extends Equatable {
  const AiHistoryModel({
    required this.sessionId,
    required this.title,
    required this.messages,
  });

  factory AiHistoryModel.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'];
    final messages = rawMsgs is List
        ? rawMsgs
            .whereType<Map<String, dynamic>>()
            .map(AiMessageModel.fromJson)
            .toList()
        : const <AiMessageModel>[];

    return AiHistoryModel(
      sessionId: (json['session_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      messages: messages,
    );
  }

  final String sessionId;
  final String title;
  final List<AiMessageModel> messages;

  @override
  List<Object?> get props => [sessionId, title, messages];
}

class KnowledgeBaseItemModel extends Equatable {
  const KnowledgeBaseItemModel({
    required this.id,
    required this.sectionCode,
    required this.category,
    required this.questionAr,
    required this.questionEn,
    required this.answerAr,
    required this.answerEn,
    required this.keywords,
    required this.isActive,
  });

  factory KnowledgeBaseItemModel.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['keywords'];
    final keywords = rawKeywords is List
        ? rawKeywords.map((e) => e.toString()).toList()
        : const <String>[];

    return KnowledgeBaseItemModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse((json['id'] ?? '0').toString()) ?? 0,
      sectionCode: (json['section_code'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      questionAr: (json['question_ar'] ?? '').toString(),
      questionEn: (json['question_en'] ?? '').toString(),
      answerAr: (json['answer_ar'] ?? '').toString(),
      answerEn: (json['answer_en'] ?? '').toString(),
      keywords: keywords,
      isActive: json['is_active'] != false,
    );
  }

  final int id;
  final String sectionCode;
  final String category;
  final String questionAr;
  final String questionEn;
  final String answerAr;
  final String answerEn;
  final List<String> keywords;
  final bool isActive;

  @override
  List<Object?> get props => [
        id,
        sectionCode,
        category,
        questionAr,
        questionEn,
        answerAr,
        answerEn,
        keywords,
        isActive,
      ];
}
