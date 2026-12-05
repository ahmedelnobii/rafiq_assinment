import 'package:equatable/equatable.dart';

class ChatChannelModel extends Equatable {
  const ChatChannelModel({
    required this.key,
    required this.label,
    required this.unreadCount,
    required this.socketChannel,
  });

  factory ChatChannelModel.fromJson(Map<String, dynamic> json) {
    return ChatChannelModel(
      key: (json['key'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      unreadCount: json['unread_count'] is int
          ? json['unread_count'] as int
          : int.tryParse((json['unread_count'] ?? '0').toString()) ?? 0,
      socketChannel: (json['socket_channel'] ?? '').toString(),
    );
  }

  final String key;
  final String label;
  final int unreadCount;
  final String socketChannel;

  ChatChannelModel copyWith({
    String? key,
    String? label,
    int? unreadCount,
    String? socketChannel,
  }) {
    return ChatChannelModel(
      key: key ?? this.key,
      label: label ?? this.label,
      unreadCount: unreadCount ?? this.unreadCount,
      socketChannel: socketChannel ?? this.socketChannel,
    );
  }

  @override
  List<Object?> get props => [key, label, unreadCount, socketChannel];
}
