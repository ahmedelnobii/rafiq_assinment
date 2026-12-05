import 'package:equatable/equatable.dart';

enum RealtimeStatus {
  disconnected,
  offline,
  connecting,
  connected,
  reconnecting,
  error,
}

class RealtimeConnectionState extends Equatable {
  const RealtimeConnectionState({
    this.status = RealtimeStatus.disconnected,
    this.reconnectAttempt = 0,
    this.errorMessage,
  });

  final RealtimeStatus status;
  final int reconnectAttempt;
  final String? errorMessage;

  bool get isConnected => status == RealtimeStatus.connected;
  bool get isReconnecting => status == RealtimeStatus.reconnecting;
  bool get isOffline => status == RealtimeStatus.offline;

  RealtimeConnectionState copyWith({
    RealtimeStatus? status,
    int? reconnectAttempt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RealtimeConnectionState(
      status: status ?? this.status,
      reconnectAttempt: reconnectAttempt ?? this.reconnectAttempt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, reconnectAttempt, errorMessage];
}

class RealtimeIncomingEvent extends Equatable {
  const RealtimeIncomingEvent({
    required this.channelName,
    required this.eventName,
    required this.payload,
  });

  final String channelName;
  final String eventName;
  final Map<String, dynamic> payload;

  @override
  List<Object?> get props => [channelName, eventName, payload];
}

class RealtimeTypingEvent extends Equatable {
  const RealtimeTypingEvent({
    required this.channelName,
    required this.chatId,
    required this.isTyping,
    this.sender,
    this.senderName,
  });

  final String channelName;
  final String chatId;
  final bool isTyping;
  final String? sender;
  final String? senderName;

  bool get isFromCurrentUser => (sender ?? '').toLowerCase() == 'user';

  @override
  List<Object?> get props => [channelName, chatId, isTyping, sender, senderName];
}
