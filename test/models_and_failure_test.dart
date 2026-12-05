import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq_assiment/core/error/dio_failure_mapper.dart';
import 'package:rafiq_assiment/core/error/failure.dart';
import 'package:rafiq_assiment/features/ai_chat/data/models/ai_models.dart';
import 'package:rafiq_assiment/features/auth/data/models/user_model.dart';
import 'package:rafiq_assiment/features/provider_chat/data/models/chat_message_model.dart';
import 'package:rafiq_assiment/features/provider_chat/data/models/chats_list_response_model.dart';

void main() {
  group('Live JSON Model Parsing', () {
    test('parses UserModel from live login response', () {
      final user = UserModel.fromJson({
        'id': '111',
        'full_name': 'Elnoby Test',
        'phone': '777987654',
        'email': 'elnoby@gmail.com',
        'date_of_birth': '1998-01-01',
        'gender': 'male',
        'nationality': 'Yemeni',
        'city': 'Sanaa',
        'avatar_url': null,
        'bookings_count': 0,
        'appointments_count': 0,
        'favorites_count': 0,
      });

      expect(user.id, '111');
      expect(user.fullName, 'Elnoby Test');
      expect(user.email, 'elnoby@gmail.com');
      expect(user.city, 'Sanaa');
    });

    test('parses ChatsListResponseModel including root channels and realtime', () {
      final envelope = <String, dynamic>{
        'success': true,
        'message': 'تم جلب المحادثات',
        'data': [
          {
            'id': 'support-60',
            'conversation_id': '60',
            'name': 'Elnoby Test',
            'last_message': 'مرحباً بك',
            'time': '08:09 PM',
            'updated_at': '2026-12-05T20:09:49+00:00',
            'tag': 'الدعم',
            'category': 'support',
            'channel': 'support',
            'socket_channel': 'chat.support.60',
            'avatar_type': 'circle',
            'unread_count': 2,
            'pinned_booking': null,
          },
        ],
        'channels': [
          {
            'key': 'support',
            'label': 'الدعم',
            'unread_count': 2,
            'socket_channel': 'inbox.111.support',
          },
        ],
        'realtime': {
          'key': 'rafeq-reverb-key',
          'host': 'rafeq.fassla.net',
          'port': 443,
          'scheme': 'wss',
          'auth_endpoint': 'https://rafeq.fassla.net/api/v1/broadcasting/auth',
        },
      };

      final parsed = ChatsListResponseModel.fromEnvelope(envelope);
      expect(parsed.threads.length, 1);
      expect(parsed.threads.first.id, 'support-60');
      expect(parsed.threads.first.socketChannel, 'chat.support.60');
      expect(parsed.channels.length, 1);
      expect(parsed.channels.first.socketChannel, 'inbox.111.support');
      expect(parsed.realtimeConfig?.host, 'rafeq.fassla.net');
      expect(parsed.realtimeConfig?.port, 443);
      expect(parsed.realtimeConfig?.isValid, isTrue);
    });

    test('parses ChatMessageModel from live Reverb inbox.updated payload', () {
      final msg = ChatMessageModel.fromJson({
        'id': '255',
        'chat_id': 'support-60',
        'channel': 'support',
        'conversation_id': '60',
        'sender': 'user',
        'text': 'Ping event check',
        'image_url': null,
        'is_attachment': false,
        'time': '08:11 PM',
        'attachment': null,
        'unread_count': 0,
      });

      expect(msg.id, '255');
      expect(msg.isMine, isTrue);
      expect(msg.deliveryStatus, MessageDeliveryStatus.sent);
    });

    test('parses AiReplyModel and KnowledgeBaseItemModel', () {
      final reply = AiReplyModel.fromJson({
        'reply': 'أهلاً بك!',
        'intent_group': 'General',
        'session_id': 'session_123',
        'conversation_id': 24,
        'locale': 'ar',
        'suggested_actions': ['استكشاف خدمات رفيق'],
      });
      expect(reply.sessionId, 'session_123');
      expect(reply.suggestedActions, ['استكشاف خدمات رفيق']);

      final kb = KnowledgeBaseItemModel.fromJson({
        'id': 1,
        'section_code': '0_greetings',
        'category': 'General',
        'question_ar': 'مرحباً',
        'question_en': 'Hello',
        'answer_ar': 'أهلاً بك',
        'answer_en': 'Welcome',
        'keywords': ['hi', 'hello'],
        'is_active': true,
      });
      expect(kb.id, 1);
      expect(kb.keywords.length, 2);
    });
  });

  group('DioFailureMapper', () {
    test('maps 422 response to ValidationFailure with fieldErrors', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/auth/login'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/auth/login'),
          statusCode: 422,
          data: {
            'success': false,
            'message': 'خطأ في البيانات',
            'errors': {
              'email': ['البريد الإلكتروني غير صحيح'],
            },
          },
        ),
      );

      final failure = DioFailureMapper.map(err);
      expect(failure, isA<ValidationFailure>());
      expect(
        (failure as ValidationFailure).firstErrorFor('email'),
        'البريد الإلكتروني غير صحيح',
      );
    });

    test('maps 401 to UnauthorizedFailure', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/home/chats'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/home/chats'),
          statusCode: 401,
          data: {'success': false, 'message': 'غير مصرح'},
        ),
      );

      expect(DioFailureMapper.map(err), isA<UnauthorizedFailure>());
    });

    test('maps connection timeout to NetworkFailure', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/home/chats'),
        type: DioExceptionType.connectionTimeout,
      );

      expect(DioFailureMapper.map(err), isA<NetworkFailure>());
    });
  });
}
