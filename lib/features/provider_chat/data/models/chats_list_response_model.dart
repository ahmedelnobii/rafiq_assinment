import 'package:equatable/equatable.dart';

import '../../../../core/realtime/realtime_config_model.dart';
import 'chat_channel_model.dart';
import 'chat_thread_model.dart';

class ChatsListResponseModel extends Equatable {
  const ChatsListResponseModel({
    required this.threads,
    required this.channels,
    this.realtimeConfig,
  });

  factory ChatsListResponseModel.fromEnvelope(Map<String, dynamic> body) {
    final rawData = body['data'];
    final threads = rawData is List
        ? rawData
            .whereType<Map<String, dynamic>>()
            .map(ChatThreadModel.fromJson)
            .toList()
        : const <ChatThreadModel>[];

    final rawChannels = body['channels'];
    final channels = rawChannels is List
        ? rawChannels
            .whereType<Map<String, dynamic>>()
            .map(ChatChannelModel.fromJson)
            .toList()
        : const <ChatChannelModel>[];

    final rawRealtime = body['realtime'];
    final realtimeConfig = rawRealtime is Map<String, dynamic>
        ? RealtimeConfigModel.fromJson(rawRealtime)
        : null;

    return ChatsListResponseModel(
      threads: threads,
      channels: channels,
      realtimeConfig:
          realtimeConfig != null && realtimeConfig.isValid ? realtimeConfig : null,
    );
  }

  final List<ChatThreadModel> threads;
  final List<ChatChannelModel> channels;
  final RealtimeConfigModel? realtimeConfig;

  @override
  List<Object?> get props => [threads, channels, realtimeConfig];
}
