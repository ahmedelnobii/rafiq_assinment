import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/realtime/pusher_realtime_service.dart';
import '../../../../core/realtime/realtime_connection_status.dart';
import '../../data/models/chat_channel_model.dart';
import '../../data/models/chat_message_model.dart';
import '../../data/models/chat_thread_model.dart';
import '../../data/repositories/provider_chat_repository.dart';

enum InboxStatus { initial, loading, loaded, failure }

class InboxState extends Equatable {
  const InboxState({
    this.status = InboxStatus.initial,
    this.threads = const [],
    this.channels = const [],
    this.selectedChannel,
    this.unreadOnly = false,
    this.isOpeningChat = false,
    this.openedChat,
    this.errorMessage,
    this.connectionState = const RealtimeConnectionState(),
  });

  final InboxStatus status;
  final List<ChatThreadModel> threads;
  final List<ChatChannelModel> channels;
  final String? selectedChannel;
  final bool unreadOnly;
  final bool isOpeningChat;
  final ChatThreadModel? openedChat;
  final String? errorMessage;
  final RealtimeConnectionState connectionState;

  int get totalUnread =>
      channels.fold<int>(0, (sum, c) => sum + c.unreadCount);

  InboxState copyWith({
    InboxStatus? status,
    List<ChatThreadModel>? threads,
    List<ChatChannelModel>? channels,
    String? selectedChannel,
    bool clearSelectedChannel = false,
    bool? unreadOnly,
    bool? isOpeningChat,
    ChatThreadModel? openedChat,
    bool clearOpenedChat = false,
    String? errorMessage,
    bool clearError = false,
    RealtimeConnectionState? connectionState,
  }) {
    return InboxState(
      status: status ?? this.status,
      threads: threads ?? this.threads,
      channels: channels ?? this.channels,
      selectedChannel: clearSelectedChannel
          ? null
          : (selectedChannel ?? this.selectedChannel),
      unreadOnly: unreadOnly ?? this.unreadOnly,
      isOpeningChat: isOpeningChat ?? this.isOpeningChat,
      openedChat: clearOpenedChat ? null : (openedChat ?? this.openedChat),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      connectionState: connectionState ?? this.connectionState,
    );
  }

  @override
  List<Object?> get props => [
        status,
        threads,
        channels,
        selectedChannel,
        unreadOnly,
        isOpeningChat,
        openedChat,
        errorMessage,
        connectionState,
      ];
}

@injectable
class InboxCubit extends Cubit<InboxState> {
  InboxCubit(
    this._repository,
    this._realtimeService,
  ) : super(
          InboxState(connectionState: _realtimeService.currentState),
        ) {
    _connSub = _realtimeService.connectionStateStream.listen((connState) {
      emit(state.copyWith(connectionState: connState));
    });
    _reconnectSub = _realtimeService.onReconnected.listen((_) {
      loadChats(silent: true);
    });
    _eventSub = _realtimeService.eventsStream.listen(_handleRealtimeEvent);
  }

  final ProviderChatRepository _repository;
  final PusherRealtimeService _realtimeService;

  StreamSubscription<RealtimeConnectionState>? _connSub;
  StreamSubscription<void>? _reconnectSub;
  StreamSubscription<RealtimeIncomingEvent>? _eventSub;

  Future<void> loadChats({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(status: InboxStatus.loading, clearError: true));
    }

    final result = await _repository.getChats(
      channel: state.selectedChannel,
      unreadOnly: state.unreadOnly,
    );

    result.fold(
      (failure) {
        if (!silent || state.threads.isEmpty) {
          emit(
            state.copyWith(
              status: InboxStatus.failure,
              errorMessage: failure.message,
            ),
          );
        }
      },
      (response) {
        emit(
          state.copyWith(
            status: InboxStatus.loaded,
            threads: response.threads,
            channels: response.channels.isNotEmpty
                ? response.channels
                : state.channels,
            clearError: true,
          ),
        );

        final realtimeConfig = response.realtimeConfig;
        if (realtimeConfig != null && realtimeConfig.isValid) {
          _realtimeService.connect(realtimeConfig);
        }
        final inboxChannels = response.channels
            .map((c) => c.socketChannel)
            .where((ch) => ch.isNotEmpty);
        if (inboxChannels.isNotEmpty) {
          _realtimeService.subscribeManyPrivate(inboxChannels);
        }
      },
    );
  }

  Future<void> selectChannel(String? channelKey) async {
    if (channelKey == state.selectedChannel && !state.unreadOnly) return;
    emit(
      state.copyWith(
        selectedChannel: channelKey,
        clearSelectedChannel: channelKey == null,
        unreadOnly: false,
      ),
    );
    await loadChats();
  }

  Future<void> toggleUnreadOnly() async {
    final nextUnread = !state.unreadOnly;
    emit(
      state.copyWith(
        unreadOnly: nextUnread,
        clearSelectedChannel: true,
      ),
    );
    await loadChats();
  }

  Future<void> openChat({
    required String channel,
    int? providerId,
  }) async {
    emit(
      state.copyWith(
        isOpeningChat: true,
        clearOpenedChat: true,
        clearError: true,
      ),
    );

    final result = await _repository.openChat(
      channel: channel,
      providerId: providerId,
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          isOpeningChat: false,
          errorMessage: failure.message,
        ),
      ),
      (thread) {
        final exists = state.threads.any((t) => t.id == thread.id);
        final updated = exists
            ? state.threads
            : <ChatThreadModel>[thread, ...state.threads];
        emit(
          state.copyWith(
            isOpeningChat: false,
            openedChat: thread,
            threads: updated,
            status: InboxStatus.loaded,
          ),
        );
      },
    );
  }

  void clearOpenedChat() {
    emit(state.copyWith(clearOpenedChat: true));
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  void markThreadReadLocally(String chatId) {
    final idx = state.threads.indexWhere((t) => t.id == chatId);
    if (idx == -1) return;

    final thread = state.threads[idx];
    if (thread.unreadCount == 0) return;

    final removedUnread = thread.unreadCount;
    final updatedThreads = List<ChatThreadModel>.from(state.threads);
    updatedThreads[idx] = thread.copyWith(unreadCount: 0);

    final updatedChannels = state.channels.map((c) {
      if (c.key == thread.channel) {
        final next = c.unreadCount - removedUnread;
        return c.copyWith(unreadCount: next < 0 ? 0 : next);
      }
      return c;
    }).toList();

    emit(
      state.copyWith(
        threads: updatedThreads,
        channels: updatedChannels,
      ),
    );
  }

  Future<void> reconnectRealtime() => _realtimeService.reconnectNow();

  void _handleRealtimeEvent(RealtimeIncomingEvent event) {
    final message = ChatMessageModel.fromJson(event.payload);
    if (message.chatId.isEmpty) return;

    final existingIdx =
        state.threads.indexWhere((t) => t.id == message.chatId);

    if (existingIdx == -1) {
      // A brand-new thread arrived — refresh inbox silently from Dio
      loadChats(silent: true);
      return;
    }

    final existing = state.threads[existingIdx];
    final previewText = message.text.isNotEmpty
        ? message.text
        : (message.hasImage ? '📷 صورة مرفقة' : existing.lastMessage);

    final updatedThread = existing.copyWith(
      lastMessage: previewText,
      time: message.time.isNotEmpty ? message.time : existing.time,
      unreadCount: message.isMine ? existing.unreadCount : message.unreadCount,
    );

    final updatedThreads = List<ChatThreadModel>.from(state.threads)
      ..removeAt(existingIdx)
      ..insert(0, updatedThread);

    final updatedChannels = state.channels.map((c) {
      if (c.key == message.channel && !message.isMine) {
        final delta = updatedThread.unreadCount - existing.unreadCount;
        if (delta > 0) {
          return c.copyWith(unreadCount: c.unreadCount + delta);
        }
      }
      return c;
    }).toList();

    emit(
      state.copyWith(
        threads: updatedThreads,
        channels: updatedChannels,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _connSub?.cancel();
    await _reconnectSub?.cancel();
    await _eventSub?.cancel();
    return super.close();
  }
}
