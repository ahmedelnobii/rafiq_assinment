import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';

import '../../../../core/realtime/pusher_realtime_service.dart';
import '../../../../core/realtime/realtime_connection_status.dart';
import '../../../../core/utils/image_picker_helper.dart';
import '../../data/models/chat_message_model.dart';
import '../../data/models/chat_thread_model.dart';
import '../../data/repositories/provider_chat_repository.dart';

enum ChatRoomStatus { initial, loading, loaded, failure }

class ChatRoomState extends Equatable {
  const ChatRoomState({
    this.status = ChatRoomStatus.initial,
    this.thread,
    this.messages = const [],
    this.selectedImage,
    this.isSyncingAfterReconnect = false,
    this.isOtherUserTyping = false,
    this.typingUserName,
    this.errorMessage,
    this.transientError,
    this.connectionState = const RealtimeConnectionState(),
  });

  final ChatRoomStatus status;
  final ChatThreadModel? thread;
  final List<ChatMessageModel> messages;
  final File? selectedImage;
  final bool isSyncingAfterReconnect;
  final bool isOtherUserTyping;
  final String? typingUserName;
  final String? errorMessage;
  final String? transientError;
  final RealtimeConnectionState connectionState;

  bool get hasSendingMessages =>
      messages.any((m) => m.deliveryStatus == MessageDeliveryStatus.sending);

  ChatRoomState copyWith({
    ChatRoomStatus? status,
    ChatThreadModel? thread,
    List<ChatMessageModel>? messages,
    File? selectedImage,
    bool clearSelectedImage = false,
    bool? isSyncingAfterReconnect,
    bool? isOtherUserTyping,
    String? typingUserName,
    bool clearTypingUser = false,
    String? errorMessage,
    bool clearError = false,
    String? transientError,
    bool clearTransientError = false,
    RealtimeConnectionState? connectionState,
  }) {
    return ChatRoomState(
      status: status ?? this.status,
      thread: thread ?? this.thread,
      messages: messages ?? this.messages,
      selectedImage:
          clearSelectedImage ? null : (selectedImage ?? this.selectedImage),
      isSyncingAfterReconnect:
          isSyncingAfterReconnect ?? this.isSyncingAfterReconnect,
      isOtherUserTyping: isOtherUserTyping ?? this.isOtherUserTyping,
      typingUserName:
          clearTypingUser ? null : (typingUserName ?? this.typingUserName),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      transientError: clearTransientError
          ? null
          : (transientError ?? this.transientError),
      connectionState: connectionState ?? this.connectionState,
    );
  }

  @override
  List<Object?> get props => [
        status,
        thread,
        messages,
        selectedImage,
        isSyncingAfterReconnect,
        isOtherUserTyping,
        typingUserName,
        errorMessage,
        transientError,
        connectionState,
      ];
}

@injectable
class ChatRoomCubit extends Cubit<ChatRoomState> {
  ChatRoomCubit(
    this._repository,
    this._realtimeService,
    this._imagePickerHelper,
  ) : super(
          ChatRoomState(connectionState: _realtimeService.currentState),
        );

  final ProviderChatRepository _repository;
  final PusherRealtimeService _realtimeService;
  final ImagePickerHelper _imagePickerHelper;

  StreamSubscription<RealtimeConnectionState>? _connSub;
  StreamSubscription<void>? _reconnectSub;
  StreamSubscription<RealtimeIncomingEvent>? _eventSub;
  StreamSubscription<RealtimeTypingEvent>? _typingSub;

  Timer? _remoteTypingTimer;
  Timer? _localTypingStopTimer;
  DateTime? _lastTypingSentAt;

  String? _activeSocketChannel;

  Future<void> init(ChatThreadModel thread) async {
    emit(
      state.copyWith(
        thread: thread,
        status: ChatRoomStatus.loading,
        connectionState: _realtimeService.currentState,
        clearError: true,
        clearTransientError: true,
      ),
    );

    _setupRealtimeListeners(thread);
    await loadMessages();
  }

  void _setupRealtimeListeners(ChatThreadModel thread) {
    _connSub?.cancel();
    _reconnectSub?.cancel();
    _eventSub?.cancel();
    _typingSub?.cancel();

    _connSub = _realtimeService.connectionStateStream.listen((connState) {
      emit(state.copyWith(connectionState: connState));
    });

    _reconnectSub = _realtimeService.onReconnected.listen((_) {
      _syncMissedMessagesAfterReconnect();
    });

    _eventSub = _realtimeService.eventsStream.listen(_handleIncomingEvent);
    _typingSub = _realtimeService.typingStream.listen(_handleTypingEvent);

    if (thread.socketChannel.isNotEmpty) {
      _activeSocketChannel = thread.socketChannel;
      _realtimeService.subscribePrivate(thread.socketChannel);
    }
  }

  Future<void> loadMessages({bool silent = false}) async {
    final thread = state.thread;
    if (thread == null) return;

    if (!silent) {
      emit(state.copyWith(status: ChatRoomStatus.loading, clearError: true));
    }

    final result = await _repository.getMessages(thread.id);
    result.fold(
      (failure) {
        if (!silent || state.messages.isEmpty) {
          emit(
            state.copyWith(
              status: ChatRoomStatus.failure,
              errorMessage: failure.message,
            ),
          );
        }
      },
      (remoteMessages) {
        final failedLocal = state.messages
            .where((m) => m.deliveryStatus == MessageDeliveryStatus.failed)
            .toList();
        emit(
          state.copyWith(
            status: ChatRoomStatus.loaded,
            messages: [...remoteMessages, ...failedLocal],
            clearError: true,
          ),
        );
      },
    );
  }

  Future<void> _syncMissedMessagesAfterReconnect() async {
    final thread = state.thread;
    if (thread == null) return;

    emit(state.copyWith(isSyncingAfterReconnect: true));
    final result = await _repository.getMessages(thread.id);
    result.fold(
      (_) => emit(state.copyWith(isSyncingAfterReconnect: false)),
      (remoteMessages) {
        final failedLocal = state.messages
            .where((m) => m.deliveryStatus == MessageDeliveryStatus.failed)
            .toList();
        final sendingLocal = state.messages
            .where((m) => m.deliveryStatus == MessageDeliveryStatus.sending)
            .toList();
        emit(
          state.copyWith(
            status: ChatRoomStatus.loaded,
            messages: [...remoteMessages, ...sendingLocal, ...failedLocal],
            isSyncingAfterReconnect: false,
          ),
        );
      },
    );
  }

  Future<void> pickImage(ImageSource source) async {
    emit(state.copyWith(clearTransientError: true));
    final result = await _imagePickerHelper.pickValidatedImage(source: source);
    result.fold(
      (failure) => emit(state.copyWith(transientError: failure.message)),
      (file) {
        if (file != null) {
          emit(state.copyWith(selectedImage: file));
        }
      },
    );
  }

  void clearSelectedImage() {
    emit(state.copyWith(clearSelectedImage: true));
  }

  void clearTransientError() {
    emit(state.copyWith(clearTransientError: true));
  }

  void onTextChanged(String text) {
    final thread = state.thread;
    if (thread == null || thread.socketChannel.isEmpty) return;

    final hasText = text.trim().isNotEmpty;
    if (!hasText) {
      _stopLocalTyping();
      return;
    }

    final now = DateTime.now();
    if (_lastTypingSentAt == null ||
        now.difference(_lastTypingSentAt!) >= const Duration(seconds: 2)) {
      _lastTypingSentAt = now;
      _realtimeService.sendTyping(
        rawChannelName: thread.socketChannel,
        chatId: thread.id,
        isTyping: true,
      );
    }

    _localTypingStopTimer?.cancel();
    _localTypingStopTimer = Timer(
      const Duration(milliseconds: 2500),
      _stopLocalTyping,
    );
  }

  void _stopLocalTyping() {
    _localTypingStopTimer?.cancel();
    _localTypingStopTimer = null;
    if (_lastTypingSentAt == null) return;
    _lastTypingSentAt = null;
    final thread = state.thread;
    if (thread != null && thread.socketChannel.isNotEmpty) {
      _realtimeService.sendTyping(
        rawChannelName: thread.socketChannel,
        chatId: thread.id,
        isTyping: false,
      );
    }
  }

  Future<void> sendMessage(String rawText) async {
    final thread = state.thread;
    if (thread == null) return;

    final text = rawText.trim();
    final imageFile = state.selectedImage;
    if (text.isEmpty && imageFile == null) return;

    _stopLocalTyping();

    final localId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final optimisticMessage = ChatMessageModel(
      id: localId,
      chatId: thread.id,
      channel: thread.channel,
      conversationId: thread.conversationId,
      sender: 'user',
      text: text,
      isAttachment: imageFile != null,
      time: DateFormat('hh:mm a').format(DateTime.now()),
      unreadCount: 0,
      localImagePath: imageFile?.path,
      deliveryStatus: MessageDeliveryStatus.sending,
    );

    emit(
      state.copyWith(
        status: ChatRoomStatus.loaded,
        messages: [...state.messages, optimisticMessage],
        clearSelectedImage: true,
        clearTransientError: true,
      ),
    );

    await _dispatchSend(
      localId: localId,
      chatId: thread.id,
      text: text.isEmpty ? null : text,
      imageFile: imageFile,
    );
  }

  Future<void> retryFailedMessage(ChatMessageModel failedMessage) async {
    final thread = state.thread;
    if (thread == null) return;

    final updated = state.messages.map((m) {
      if (m.id == failedMessage.id) {
        return m.copyWith(deliveryStatus: MessageDeliveryStatus.sending);
      }
      return m;
    }).toList();

    emit(state.copyWith(messages: updated, clearTransientError: true));

    final file = failedMessage.localImagePath != null
        ? File(failedMessage.localImagePath!)
        : null;

    await _dispatchSend(
      localId: failedMessage.id,
      chatId: thread.id,
      text: failedMessage.text.isEmpty ? null : failedMessage.text,
      imageFile: file,
    );
  }

  Future<void> _dispatchSend({
    required String localId,
    required String chatId,
    String? text,
    File? imageFile,
  }) async {
    final result = await _repository.sendMessage(
      chatId: chatId,
      text: text,
      imageFile: imageFile,
    );

    result.fold(
      (failure) {
        final updated = state.messages.map((m) {
          if (m.id == localId) {
            return m.copyWith(deliveryStatus: MessageDeliveryStatus.failed);
          }
          return m;
        }).toList();

        emit(
          state.copyWith(
            messages: updated,
            transientError: failure.message,
          ),
        );
      },
      (savedMessage) {
        final alreadyReceivedViaSocket =
            state.messages.any((m) => m.id == savedMessage.id);

        final updated = <ChatMessageModel>[];
        for (final msg in state.messages) {
          if (msg.id == localId) {
            if (!alreadyReceivedViaSocket) {
              updated.add(
                savedMessage.copyWith(
                  deliveryStatus: MessageDeliveryStatus.sent,
                ),
              );
            }
          } else {
            updated.add(msg);
          }
        }

        emit(state.copyWith(messages: updated));
      },
    );
  }

  Future<void> reconnectRealtime() => _realtimeService.reconnectNow();

  void _handleIncomingEvent(RealtimeIncomingEvent event) {
    final thread = state.thread;
    if (thread == null) return;

    final incoming = ChatMessageModel.fromJson(event.payload);
    final matchesChatId = incoming.chatId == thread.id;
    final matchesSocketChannel = thread.socketChannel.isNotEmpty &&
        event.channelName.endsWith(thread.socketChannel);

    if (!matchesChatId && !matchesSocketChannel) return;
    if (incoming.id.isEmpty) return;

    // Deduplicate against already stored server ID
    if (state.messages.any((m) => m.id == incoming.id)) {
      return;
    }

    // If this is our own message arriving via Reverb before HTTP send finishes,
    // replace the oldest matching local optimistic message.
    if (incoming.isMine) {
      final localIdx = state.messages.indexWhere(
        (m) =>
            m.id.startsWith('local_') &&
            m.deliveryStatus == MessageDeliveryStatus.sending &&
            m.text == incoming.text,
      );
      if (localIdx != -1) {
        final updated = List<ChatMessageModel>.from(state.messages);
        updated[localIdx] = incoming.copyWith(
          deliveryStatus: MessageDeliveryStatus.sent,
        );
        emit(state.copyWith(messages: updated));
        return;
      }
    }

    if (!incoming.isMine) {
      _remoteTypingTimer?.cancel();
      _repository.markChatRead(thread.id);
    }

    emit(
      state.copyWith(
        status: ChatRoomStatus.loaded,
        messages: [...state.messages, incoming],
        isOtherUserTyping: incoming.isMine ? state.isOtherUserTyping : false,
        clearTypingUser: !incoming.isMine,
      ),
    );
  }

  void _handleTypingEvent(RealtimeTypingEvent event) {
    final thread = state.thread;
    if (thread == null || event.isFromCurrentUser) return;

    final matchesChatId = event.chatId.isNotEmpty && event.chatId == thread.id;
    final matchesSocketChannel = thread.socketChannel.isNotEmpty &&
        event.channelName.endsWith(thread.socketChannel);
    if (!matchesChatId && !matchesSocketChannel) return;

    _remoteTypingTimer?.cancel();
    if (!event.isTyping) {
      emit(
        state.copyWith(isOtherUserTyping: false, clearTypingUser: true),
      );
      return;
    }

    emit(
      state.copyWith(
        isOtherUserTyping: true,
        typingUserName: event.senderName,
      ),
    );

    _remoteTypingTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) {
        emit(
          state.copyWith(isOtherUserTyping: false, clearTypingUser: true),
        );
      }
    });
  }

  @override
  Future<void> close() async {
    _stopLocalTyping();
    _remoteTypingTimer?.cancel();
    await _connSub?.cancel();
    await _reconnectSub?.cancel();
    await _eventSub?.cancel();
    await _typingSub?.cancel();
    if (_activeSocketChannel != null) {
      _realtimeService.unsubscribePrivate(_activeSocketChannel!);
    }
    return super.close();
  }
}
