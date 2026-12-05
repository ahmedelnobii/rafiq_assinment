import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../data/models/ai_models.dart';
import '../../data/repositories/ai_chat_repository.dart';

enum AiChatStatus { initial, loadingHistory, ready, sending, clearing }

class AiChatState extends Equatable {
  const AiChatState({
    this.status = AiChatStatus.initial,
    this.sessionId,
    this.messages = const [],
    this.suggestedActions = const [
      'ما هي خدمات تطبيق رفيق؟',
      'كيف أحجز موعداً مع طبيب؟',
      'التواصل مع الدعم الفني',
    ],
    this.errorMessage,
  });

  final AiChatStatus status;
  final String? sessionId;
  final List<AiMessageModel> messages;
  final List<String> suggestedActions;
  final String? errorMessage;

  AiChatState copyWith({
    AiChatStatus? status,
    String? sessionId,
    bool clearSessionId = false,
    List<AiMessageModel>? messages,
    List<String>? suggestedActions,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AiChatState(
      status: status ?? this.status,
      sessionId: clearSessionId ? null : (sessionId ?? this.sessionId),
      messages: messages ?? this.messages,
      suggestedActions: suggestedActions ?? this.suggestedActions,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        sessionId,
        messages,
        suggestedActions,
        errorMessage,
      ];
}

@injectable
class AiChatCubit extends Cubit<AiChatState> {
  AiChatCubit(this._repository) : super(const AiChatState());

  final AiChatRepository _repository;

  Future<void> loadHistory() async {
    emit(state.copyWith(status: AiChatStatus.loadingHistory, clearError: true));
    final result = await _repository.loadSavedHistory();
    result.fold(
      (_) => emit(state.copyWith(status: AiChatStatus.ready)),
      (history) {
        if (history == null) {
          emit(state.copyWith(status: AiChatStatus.ready));
        } else {
          emit(
            state.copyWith(
              status: AiChatStatus.ready,
              sessionId: history.sessionId,
              messages: history.messages,
            ),
          );
        }
      },
    );
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.status == AiChatStatus.sending) return;

    final userMessage = AiMessageModel(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      role: 'user',
      content: text,
    );

    emit(
      state.copyWith(
        status: AiChatStatus.sending,
        messages: [...state.messages, userMessage],
        clearError: true,
      ),
    );

    final result = await _repository.sendMessage(
      message: text,
      sessionId: state.sessionId,
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AiChatStatus.ready,
          errorMessage: failure.message,
        ),
      ),
      (reply) {
        final assistantMsg = AiMessageModel(
          id: 'a_${DateTime.now().microsecondsSinceEpoch}',
          role: 'assistant',
          content: reply.reply,
          intentGroup: reply.intentGroup,
        );
        emit(
          state.copyWith(
            status: AiChatStatus.ready,
            sessionId: reply.sessionId,
            messages: [...state.messages, assistantMsg],
            suggestedActions: reply.suggestedActions.isNotEmpty
                ? reply.suggestedActions
                : state.suggestedActions,
          ),
        );
      },
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  Future<void> clearConversation() async {
    emit(state.copyWith(status: AiChatStatus.clearing, clearError: true));
    final result = await _repository.clearHistory();
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AiChatStatus.ready,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(
        const AiChatState(status: AiChatStatus.ready),
      ),
    );
  }
}
