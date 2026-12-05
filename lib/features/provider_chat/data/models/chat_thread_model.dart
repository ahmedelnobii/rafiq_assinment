import 'package:equatable/equatable.dart';

class ChatThreadModel extends Equatable {
  const ChatThreadModel({
    required this.id,
    required this.conversationId,
    required this.name,
    required this.lastMessage,
    required this.time,
    required this.updatedAt,
    required this.tag,
    required this.category,
    required this.channel,
    required this.socketChannel,
    required this.avatarType,
    required this.unreadCount,
    this.pinnedBooking,
  });

  factory ChatThreadModel.fromJson(Map<String, dynamic> json) {
    return ChatThreadModel(
      id: (json['id'] ?? json['chat_id'] ?? json['public_id'] ?? '').toString(),
      conversationId: (json['conversation_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      lastMessage: (json['last_message'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
      tag: (json['tag'] ?? '').toString(),
      category: (json['category'] ?? json['channel'] ?? 'support').toString(),
      channel: (json['channel'] ?? json['category'] ?? 'support').toString(),
      socketChannel: (json['socket_channel'] ?? '').toString(),
      avatarType: (json['avatar_type'] ?? 'circle').toString(),
      unreadCount: json['unread_count'] is int
          ? json['unread_count'] as int
          : int.tryParse((json['unread_count'] ?? '0').toString()) ?? 0,
      pinnedBooking: json['pinned_booking'] is Map<String, dynamic>
          ? json['pinned_booking'] as Map<String, dynamic>
          : null,
    );
  }

  final String id;
  final String conversationId;
  final String name;
  final String lastMessage;
  final String time;
  final String updatedAt;
  final String tag;
  final String category;
  final String channel;
  final String socketChannel;
  final String avatarType;
  final int unreadCount;
  final Map<String, dynamic>? pinnedBooking;

  ChatThreadModel copyWith({
    String? lastMessage,
    String? time,
    String? updatedAt,
    int? unreadCount,
  }) {
    return ChatThreadModel(
      id: id,
      conversationId: conversationId,
      name: name,
      lastMessage: lastMessage ?? this.lastMessage,
      time: time ?? this.time,
      updatedAt: updatedAt ?? this.updatedAt,
      tag: tag,
      category: category,
      channel: channel,
      socketChannel: socketChannel,
      avatarType: avatarType,
      unreadCount: unreadCount ?? this.unreadCount,
      pinnedBooking: pinnedBooking,
    );
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        name,
        lastMessage,
        time,
        updatedAt,
        tag,
        category,
        channel,
        socketChannel,
        avatarType,
        unreadCount,
        pinnedBooking,
      ];
}
