import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../data/models/ai_models.dart';
import '../../data/repositories/ai_chat_repository.dart';

enum KnowledgeBaseStatus { initial, loading, loaded, failure }

class KnowledgeBaseState extends Equatable {
  const KnowledgeBaseState({
    this.status = KnowledgeBaseStatus.initial,
    this.items = const [],
    this.query = '',
    this.selectedCategory,
    this.errorMessage,
  });

  final KnowledgeBaseStatus status;
  final List<KnowledgeBaseItemModel> items;
  final String query;
  final String? selectedCategory;
  final String? errorMessage;

  KnowledgeBaseState copyWith({
    KnowledgeBaseStatus? status,
    List<KnowledgeBaseItemModel>? items,
    String? query,
    String? selectedCategory,
    bool clearCategory = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return KnowledgeBaseState(
      status: status ?? this.status,
      items: items ?? this.items,
      query: query ?? this.query,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        query,
        selectedCategory,
        errorMessage,
      ];
}

@injectable
class KnowledgeBaseCubit extends Cubit<KnowledgeBaseState> {
  KnowledgeBaseCubit(this._repository) : super(const KnowledgeBaseState());

  final AiChatRepository _repository;
  Timer? _debounce;

  Future<void> search({String? query, String? category}) async {
    final nextQuery = query ?? state.query;
    emit(
      state.copyWith(
        status: KnowledgeBaseStatus.loading,
        query: nextQuery,
        selectedCategory: category,
        clearCategory: category == null && query == null,
        clearError: true,
      ),
    );

    final result = await _repository.searchKnowledgeBase(
      query: nextQuery,
      category: category ?? state.selectedCategory,
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: KnowledgeBaseStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (items) => emit(
        state.copyWith(
          status: KnowledgeBaseStatus.loaded,
          items: items,
        ),
      ),
    );
  }

  void onQueryChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      search(query: query, category: state.selectedCategory);
    });
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
