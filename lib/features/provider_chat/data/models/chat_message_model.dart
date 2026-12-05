import 'package:equatable/equatable.dart';

enum MessageDeliveryStatus { sending, sent, failed }

class ChatMessageModel extends Equatable {
  const ChatMessageModel({
    required this.id,
    required this.chatId,
    required this.channel,
    required this.conversationId,
    required this.sender,
    required this.text,
    required this.isAttachment,
    required this.time,
    required this.unreadCount,
    this.imageUrl,
    this.attachment,
    this.localImagePath,
    this.deliveryStatus = MessageDeliveryStatus.sent,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image_url'] ?? json['image'];
    final imageStr =
        rawImage != null && rawImage.toString().trim().isNotEmpty
            ? rawImage.toString().trim()
            : null;
    return ChatMessageModel(
      id: (json['id'] ?? '').toString(),
      chatId: (json['chat_id'] ?? '').toString(),
      channel: (json['channel'] ?? 'support').toString(),
      conversationId: (json['conversation_id'] ?? '').toString(),
      sender: (json['sender'] ?? 'provider').toString(),
      text: (json['text'] ?? json['message'] ?? '').toString(),
      imageUrl: imageStr,
      isAttachment: json['is_attachment'] == true || imageStr != null,
      time: (json['time'] ?? '').toString(),
      attachment: json['attachment'] is Map<String, dynamic>
          ? json['attachment'] as Map<String, dynamic>
          : null,
      unreadCount: json['unread_count'] is int
          ? json['unread_count'] as int
          : int.tryParse((json['unread_count'] ?? '0').toString()) ?? 0,
      deliveryStatus: MessageDeliveryStatus.sent,
    );
  }

  final String id;
  final String chatId;
  final String channel;
  final String conversationId;
  final String sender;
  final String text;
  final String? imageUrl;
  final bool isAttachment;
  final String time;
  final Map<String, dynamic>? attachment;
  final int unreadCount;

  // Local optimistic UI fields
  final String? localImagePath;
  final MessageDeliveryStatus deliveryStatus;

  bool get isMine => sender.toLowerCase() == 'user';
  bool get hasImage =>
      (imageUrl != null && imageUrl!.isNotEmpty) ||
      (localImagePath != null && localImagePath!.isNotEmpty);

  ChatMessageModel copyWith({
    String? id,
    String? text,
    String? imageUrl,
    bool? isAttachment,
    String? time,
    int? unreadCount,
    String? localImagePath,
    MessageDeliveryStatus? deliveryStatus,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      chatId: chatId,
      channel: channel,
      conversationId: conversationId,
      sender: sender,
      text: text ?? this.text,
      imageUrl: imageUrl ?? this.imageUrl,
      isAttachment: isAttachment ?? this.isAttachment,
      time: time ?? this.time,
      attachment: attachment,
      unreadCount: unreadCount ?? this.unreadCount,
      localImagePath: localImagePath ?? this.localImagePath,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
    );
  }

  @override
  List<Object?> get props => [
        id,
        chatId,
        channel,
        conversationId,
        sender,
        text,
        imageUrl,
        isAttachment,
        time,
        attachment,
        unreadCount,
        localImagePath,
        deliveryStatus,
      ];
}
