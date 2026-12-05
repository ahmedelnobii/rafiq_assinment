import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rafiq_assiment/core/error/failure.dart';
import 'package:rafiq_assiment/core/realtime/pusher_realtime_service.dart';
import 'package:rafiq_assiment/core/realtime/realtime_connection_status.dart';
import 'package:rafiq_assiment/core/utils/image_picker_helper.dart';
import 'package:rafiq_assiment/features/provider_chat/data/models/chat_message_model.dart';
import 'package:rafiq_assiment/features/provider_chat/data/models/chat_thread_model.dart';
import 'package:rafiq_assiment/features/provider_chat/data/repositories/provider_chat_repository.dart';
import 'package:rafiq_assiment/features/provider_chat/presentation/viewmodels/chat_room_cubit.dart';

class MockProviderChatRepository extends Mock
    implements ProviderChatRepository {}

class MockPusherRealtimeService extends Mock implements PusherRealtimeService {}

class MockImagePickerHelper extends Mock implements ImagePickerHelper {}

void main() {
  late MockProviderChatRepository repository;
  late MockPusherRealtimeService realtime;
  late MockImagePickerHelper picker;
  late StreamController<RealtimeConnectionState> connController;
  late StreamController<void> reconnectController;
  late StreamController<RealtimeIncomingEvent> eventsController;
  late StreamController<RealtimeTypingEvent> typingController;

  const sampleThread = ChatThreadModel(
    id: 'support-60',
    conversationId: '60',
    name: 'الدعم الفني',
    lastMessage: 'مرحباً',
    time: '08:09 PM',
    updatedAt: '2026-12-05T20:09:49+00:00',
    tag: 'الدعم',
    category: 'support',
    channel: 'support',
    socketChannel: 'chat.support.60',
    avatarType: 'circle',
    unreadCount: 0,
  );

  const initialMsg = ChatMessageModel(
    id: '252',
    chatId: 'support-60',
    channel: 'support',
    conversationId: '60',
    sender: 'provider',
    text: 'مرحباً بك',
    isAttachment: false,
    time: '08:09 PM',
    unreadCount: 0,
  );

  setUp(() {
    repository = MockProviderChatRepository();
    realtime = MockPusherRealtimeService();
    picker = MockImagePickerHelper();
    connController = StreamController<RealtimeConnectionState>.broadcast();
    reconnectController = StreamController<void>.broadcast();
    eventsController = StreamController<RealtimeIncomingEvent>.broadcast();
    typingController = StreamController<RealtimeTypingEvent>.broadcast();

    when(() => realtime.currentState).thenReturn(
      const RealtimeConnectionState(status: RealtimeStatus.connected),
    );
    when(() => realtime.connectionStateStream)
        .thenAnswer((_) => connController.stream);
    when(() => realtime.onReconnected)
        .thenAnswer((_) => reconnectController.stream);
    when(() => realtime.eventsStream)
        .thenAnswer((_) => eventsController.stream);
    when(() => realtime.typingStream)
        .thenAnswer((_) => typingController.stream);
    when(() => realtime.subscribePrivate(any())).thenReturn(null);
    when(() => realtime.unsubscribePrivate(any())).thenReturn(null);
    when(
      () => realtime.sendTyping(
        rawChannelName: any(named: 'rawChannelName'),
        chatId: any(named: 'chatId'),
        isTyping: any(named: 'isTyping'),
      ),
    ).thenReturn(null);
    when(() => repository.markChatRead(any()))
        .thenAnswer((_) async => const Right(unit));
  });

  tearDown(() async {
    await connController.close();
    await reconnectController.close();
    await eventsController.close();
    await typingController.close();
  });

  test('loads messages via Dio repository and subscribes to private socket',
      () async {
    when(() => repository.getMessages('support-60'))
        .thenAnswer((_) async => const Right([initialMsg]));

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    expect(cubit.state.status, ChatRoomStatus.loaded);
    expect(cubit.state.messages, [initialMsg]);
    verify(() => realtime.subscribePrivate('chat.support.60')).called(1);
    await cubit.close();
  });

  test('handles failure from Either without throwing in ViewModel', () async {
    when(() => repository.getMessages('support-60')).thenAnswer(
      (_) async => const Left(NetworkFailure('لا يوجد اتصال بالإنترنت')),
    );

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    expect(cubit.state.status, ChatRoomStatus.failure);
    expect(cubit.state.errorMessage, 'لا يوجد اتصال بالإنترنت');
    await cubit.close();
  });

  test('handles send failure -> retry -> sent delivery status lifecycle',
      () async {
    when(() => repository.getMessages('support-60'))
        .thenAnswer((_) async => const Right([initialMsg]));
    when(
      () => repository.sendMessage(
        chatId: 'support-60',
        text: 'مساعدة',
        imageFile: null,
      ),
    ).thenAnswer((_) async => const Left(NetworkFailure('انقطع النت')));

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    await cubit.sendMessage('مساعدة');
    expect(cubit.state.messages.length, 2);
    expect(
      cubit.state.messages.last.deliveryStatus,
      MessageDeliveryStatus.failed,
    );

    // Retry now succeeds
    const serverSaved = ChatMessageModel(
      id: '300',
      chatId: 'support-60',
      channel: 'support',
      conversationId: '60',
      sender: 'user',
      text: 'مساعدة',
      isAttachment: false,
      time: '08:15 PM',
      unreadCount: 0,
    );
    when(
      () => repository.sendMessage(
        chatId: 'support-60',
        text: 'مساعدة',
        imageFile: null,
      ),
    ).thenAnswer((_) async => const Right(serverSaved));

    await cubit.retryFailedMessage(cubit.state.messages.last);
    expect(cubit.state.messages.last.id, '300');
    expect(
      cubit.state.messages.last.deliveryStatus,
      MessageDeliveryStatus.sent,
    );
    await cubit.close();
  });

  test('appends incoming realtime event and deduplicates by id', () async {
    when(() => repository.getMessages('support-60'))
        .thenAnswer((_) async => const Right([initialMsg]));

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    final event = RealtimeIncomingEvent(
      channelName: 'private-inbox.111.support',
      eventName: 'inbox.updated',
      payload: const {
        'id': '299',
        'chat_id': 'support-60',
        'channel': 'support',
        'conversation_id': '60',
        'sender': 'provider',
        'text': 'كيف أساعدك؟',
        'image_url': null,
        'is_attachment': false,
        'time': '08:12 PM',
        'unread_count': 1,
      },
    );

    eventsController.add(event);
    eventsController.add(event); // duplicate
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cubit.state.messages.length, 2);
    expect(cubit.state.messages.last.id, '299');
    verify(() => repository.markChatRead('support-60')).called(1);
    await cubit.close();
  });

  test('updates connection state and syncs missed messages on reconnect',
      () async {
    const syncedMsg = ChatMessageModel(
      id: '310',
      chatId: 'support-60',
      channel: 'support',
      conversationId: '60',
      sender: 'provider',
      text: 'رسالة أثناء الانقطاع',
      isAttachment: false,
      time: '08:20 PM',
      unreadCount: 0,
    );

    var callCount = 0;
    when(() => repository.getMessages('support-60')).thenAnswer((_) async {
      callCount++;
      if (callCount == 1) return const Right([initialMsg]);
      return const Right([initialMsg, syncedMsg]);
    });

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    connController.add(
      const RealtimeConnectionState(
        status: RealtimeStatus.reconnecting,
        reconnectAttempt: 2,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state.connectionState.status, RealtimeStatus.reconnecting);
    expect(cubit.state.connectionState.reconnectAttempt, 2);

    connController.add(
      const RealtimeConnectionState(status: RealtimeStatus.connected),
    );
    reconnectController.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(cubit.state.connectionState.isConnected, isTrue);
    expect(cubit.state.messages.length, 2);
    expect(cubit.state.messages.last.id, '310');
    await cubit.close();
  });

  test('shows typing indicator on remote typing event and triggers client-typing',
      () async {
    when(() => repository.getMessages('support-60'))
        .thenAnswer((_) async => const Right([initialMsg]));

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    cubit.onTextChanged('أهلاً');
    verify(
      () => realtime.sendTyping(
        rawChannelName: 'chat.support.60',
        chatId: 'support-60',
        isTyping: true,
      ),
    ).called(1);

    typingController.add(
      const RealtimeTypingEvent(
        channelName: 'private-chat.support.60',
        chatId: 'support-60',
        isTyping: true,
        sender: 'provider',
        senderName: 'الدعم الفني',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state.isOtherUserTyping, isTrue);
    expect(cubit.state.typingUserName, 'الدعم الفني');

    typingController.add(
      const RealtimeTypingEvent(
        channelName: 'private-chat.support.60',
        chatId: 'support-60',
        isTyping: false,
        sender: 'provider',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state.isOtherUserTyping, isFalse);

    await cubit.close();
  });

  test('reflects offline state when internet disconnects', () async {
    when(() => repository.getMessages('support-60'))
        .thenAnswer((_) async => const Right([initialMsg]));

    final cubit = ChatRoomCubit(repository, realtime, picker);
    await cubit.init(sampleThread);

    connController.add(
      const RealtimeConnectionState(
        status: RealtimeStatus.offline,
        errorMessage: 'لا يوجد اتصال بالإنترنت',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cubit.state.connectionState.isOffline, isTrue);
    await cubit.close();
  });
}
