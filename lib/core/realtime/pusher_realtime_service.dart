import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../network/interceptors/auth_interceptor.dart';
import '../storage/secure_storage_service.dart';
import 'realtime_config_model.dart';
import 'realtime_connection_status.dart';

@lazySingleton
class PusherRealtimeService with WidgetsBindingObserver {
  PusherRealtimeService(
    this._storage,
    this._authInterceptor,
    this._connectivity,
  ) {
    WidgetsBinding.instance.addObserver(this);
    _tokenRefreshSub = _authInterceptor.onTokenRefreshed.listen((freshToken) {
      if (_activeConfig != null &&
          !_manualDisconnect &&
          freshToken != _activeToken) {
        _activeToken = freshToken;
        _authRecoveryAttemptedChannels.clear();
        if (_currentState.isConnected) {
          _resubscribeAllDesiredChannels(forceRecreate: true);
        }
      }
    });
    _connectivitySub =
        _connectivity.onConnectivityChanged.listen(_handleConnectivityChange);
  }

  final SecureStorageService _storage;
  final AuthInterceptor _authInterceptor;
  final Connectivity _connectivity;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  PusherChannelsClient? _client;
  RealtimeConfigModel? _activeConfig;
  String? _activeToken;

  Future<void>? _connectingFuture;
  RealtimeConfigModel? _connectingConfig;

  final Set<String> _desiredPrivateChannels = <String>{};
  final Map<String, PrivateChannel> _subscribedChannels =
      <String, PrivateChannel>{};
  final Set<String> _authRecoveryAttemptedChannels = <String>{};

  StreamSubscription<PusherChannelsClientLifeCycleState>? _lifecycleSub;
  StreamSubscription<void>? _establishedSub;
  StreamSubscription<PusherChannelsReadEvent>? _eventsSub;
  Timer? _reconnectTimer;

  bool _hasEverConnected = false;
  bool _manualDisconnect = false;
  bool _isOffline = false;
  int _reconnectAttempt = 0;

  RealtimeConnectionState _currentState = const RealtimeConnectionState();
  RealtimeConnectionState get currentState => _currentState;

  final _connectionController =
      StreamController<RealtimeConnectionState>.broadcast();
  Stream<RealtimeConnectionState> get connectionStateStream =>
      _connectionController.stream;

  final _reconnectedController = StreamController<void>.broadcast();
  Stream<void> get onReconnected => _reconnectedController.stream;

  final _eventsController = StreamController<RealtimeIncomingEvent>.broadcast();
  Stream<RealtimeIncomingEvent> get eventsStream => _eventsController.stream;

  final _typingController = StreamController<RealtimeTypingEvent>.broadcast();
  Stream<RealtimeTypingEvent> get typingStream => _typingController.stream;

  Future<void> connect(RealtimeConfigModel config) async {
    if (!config.isValid) return;

    while (_connectingFuture != null) {
      if (_connectingConfig == config) {
        return _connectingFuture!;
      }
      try {
        await _connectingFuture;
      } catch (_) {}
    }

    _connectingConfig = config;
    final future = _performConnect(config);
    _connectingFuture = future;
    try {
      await future;
    } finally {
      if (identical(_connectingFuture, future)) {
        _connectingFuture = null;
        _connectingConfig = null;
      }
    }
  }

  Future<void> _performConnect(RealtimeConfigModel config) async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return;

    final sameConfigAndToken =
        _activeConfig == config && _activeToken == token && _client != null;
    if (sameConfigAndToken &&
        (_currentState.status == RealtimeStatus.connected ||
            _currentState.status == RealtimeStatus.connecting)) {
      return;
    }

    _activeConfig = config;
    _activeToken = token;
    _manualDisconnect = false;
    _reconnectAttempt = 0;
    _cancelReconnectTimer();

    await _disposeClientOnly();
    if (_manualDisconnect) return;

    _emitState(
      const RealtimeConnectionState(status: RealtimeStatus.connecting),
    );

    final options = PusherChannelsOptions.fromHost(
      scheme: config.scheme,
      host: config.host,
      port: config.port,
      key: config.key,
      shouldSupplyMetadataQueries: true,
    );

    final client = PusherChannelsClient.websocket(
      options: options,
      minimumReconnectDelayDuration: const Duration(seconds: 2),
      connectionErrorHandler: (exception, trace, refresh) {
        if (_manualDisconnect) return;
        _scheduleBackoffReconnect(
          refresh: refresh,
          errorMessage: 'انقطع الاتصال بالخادم، جاري إعادة المحاولة...',
        );
      },
    );

    _client = client;

    _lifecycleSub = client.lifecycleStream.listen((lifeCycleState) {
      switch (lifeCycleState) {
        case PusherChannelsClientLifeCycleState.pendingConnection:
          _emitState(
            RealtimeConnectionState(
              status: _reconnectAttempt > 0
                  ? RealtimeStatus.reconnecting
                  : RealtimeStatus.connecting,
              reconnectAttempt: _reconnectAttempt,
            ),
          );
        case PusherChannelsClientLifeCycleState.establishedConnection:
          final wasReconnect = _hasEverConnected;
          _hasEverConnected = true;
          _reconnectAttempt = 0;
          _cancelReconnectTimer();
          _emitState(
            const RealtimeConnectionState(status: RealtimeStatus.connected),
          );
          if (wasReconnect && !_reconnectedController.isClosed) {
            _reconnectedController.add(null);
          }
        case PusherChannelsClientLifeCycleState.reconnecting:
          _emitState(
            RealtimeConnectionState(
              status: RealtimeStatus.reconnecting,
              reconnectAttempt: math.max(1, _reconnectAttempt),
            ),
          );
        case PusherChannelsClientLifeCycleState.connectionError:
        case PusherChannelsClientLifeCycleState.gotPusherError:
          if (!_manualDisconnect) {
            _emitState(
              RealtimeConnectionState(
                status: RealtimeStatus.error,
                reconnectAttempt: _reconnectAttempt,
                errorMessage: 'تعذر الاتصال بالمحادثة الفورية',
              ),
            );
          }
        case PusherChannelsClientLifeCycleState.disconnected:
        case PusherChannelsClientLifeCycleState.inactive:
        case PusherChannelsClientLifeCycleState.disposed:
          if (_manualDisconnect) {
            _emitState(
              const RealtimeConnectionState(
                status: RealtimeStatus.disconnected,
              ),
            );
          }
      }
    });

    _establishedSub = client.onConnectionEstablished.listen((_) {
      _resubscribeAllDesiredChannels();
    });

    _eventsSub = client.eventStream.listen(_handleRawEvent);

    try {
      await client.connect();
    } catch (_) {
      if (!_manualDisconnect) {
        _emitState(
          RealtimeConnectionState(
            status: RealtimeStatus.error,
            reconnectAttempt: _reconnectAttempt,
            errorMessage: 'تعذر الاتصال بخدمة المحادثة الفورية',
          ),
        );
      }
    }
  }

  Future<void> reconnectNow() async {
    final config = _activeConfig;
    if (config == null || !config.isValid) return;

    _manualDisconnect = false;
    _cancelReconnectTimer();
    _reconnectAttempt += 1;
    _emitState(
      RealtimeConnectionState(
        status: RealtimeStatus.reconnecting,
        reconnectAttempt: _reconnectAttempt,
      ),
    );

    final freshToken = await _storage.getToken();
    if (freshToken == null || freshToken.isEmpty) {
      _emitState(
        const RealtimeConnectionState(status: RealtimeStatus.disconnected),
      );
      return;
    }

    if (_client == null || _client!.isDisposed || freshToken != _activeToken) {
      await connect(config);
      return;
    }

    try {
      await _client!.reconnect();
    } catch (_) {
      await connect(config);
    }
  }

  void subscribePrivate(String rawChannelName) {
    final channelName = _normalizePrivateName(rawChannelName);
    if (channelName.isEmpty) return;

    _desiredPrivateChannels.add(channelName);

    if (_client != null &&
        !_client!.isDisposed &&
        _currentState.isConnected &&
        !_subscribedChannels.containsKey(channelName)) {
      _subscribeSingleChannel(channelName);
    }
  }

  void subscribeManyPrivate(Iterable<String> rawChannelNames) {
    for (final name in rawChannelNames) {
      subscribePrivate(name);
    }
  }

  void unsubscribePrivate(String rawChannelName) {
    final channelName = _normalizePrivateName(rawChannelName);
    _desiredPrivateChannels.remove(channelName);
    final channel = _subscribedChannels.remove(channelName);
    try {
      channel?.unsubscribe();
    } catch (_) {
      // Ignore cleanup errors
    }
  }

  void sendTyping({
    required String rawChannelName,
    required String chatId,
    required bool isTyping,
  }) {
    final channelName = _normalizePrivateName(rawChannelName);
    final channel = _subscribedChannels[channelName];
    if (channel == null || !_currentState.isConnected) return;
    try {
      channel.trigger(
        eventName: 'client-typing',
        data: {
          'chat_id': chatId,
          'is_typing': isTyping,
          'sender': 'user',
        },
      );
    } catch (_) {
      // Ignore client-event trigger errors if server disables client events
    }
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final hasNetwork =
        results.any((result) => result != ConnectivityResult.none);

    if (!hasNetwork) {
      _isOffline = true;
      _cancelReconnectTimer();
      if (!_manualDisconnect) {
        _emitState(
          const RealtimeConnectionState(
            status: RealtimeStatus.offline,
            errorMessage: 'لا يوجد اتصال بالإنترنت — بانتظار عودة الشبكة',
          ),
        );
      }
      return;
    }

    if (_isOffline) {
      _isOffline = false;
      if (!_manualDisconnect && _activeConfig != null) {
        reconnectNow();
      }
    }
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _hasEverConnected = false;
    _reconnectAttempt = 0;
    _cancelReconnectTimer();
    _desiredPrivateChannels.clear();
    await _disposeClientOnly();
    _activeConfig = null;
    _activeToken = null;
    _emitState(
      const RealtimeConnectionState(status: RealtimeStatus.disconnected),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_manualDisconnect &&
        _activeConfig != null &&
        !_currentState.isConnected) {
      reconnectNow();
    }
  }

  void _scheduleBackoffReconnect({
    required void Function() refresh,
    required String errorMessage,
  }) {
    if (_isOffline) return;
    _cancelReconnectTimer();
    _reconnectAttempt += 1;
    final delaySeconds = math.min(
      15,
      math.pow(2, _reconnectAttempt - 1).toInt(),
    );

    _emitState(
      RealtimeConnectionState(
        status: RealtimeStatus.reconnecting,
        reconnectAttempt: _reconnectAttempt,
        errorMessage: errorMessage,
      ),
    );

    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      if (_manualDisconnect || _client == null || _client!.isDisposed) return;
      refresh();
    });
  }

  void _resubscribeAllDesiredChannels({bool forceRecreate = false}) {
    if (forceRecreate) {
      for (final ch in _subscribedChannels.values) {
        try {
          ch.unsubscribe();
        } catch (_) {}
      }
    }
    _subscribedChannels.clear();
    _authRecoveryAttemptedChannels.clear();
    for (final channelName in _desiredPrivateChannels) {
      _subscribeSingleChannel(channelName, forceRecreate: forceRecreate);
    }
  }

  void _subscribeSingleChannel(
    String channelName, {
    bool forceRecreate = false,
  }) {
    final client = _client;
    final config = _activeConfig;
    if (client == null || client.isDisposed || config == null) {
      return;
    }

    try {
      final delegate = _DynamicPrivateChannelAuthDelegate(
        authorizationEndpoint: Uri.parse(config.authEndpoint),
        getToken: _storage.getToken,
        refreshToken: _authInterceptor.refreshTokenSafely,
        attemptedChannels: _authRecoveryAttemptedChannels,
        onAuthFailed: (exception, trace) {
          _emitState(
            RealtimeConnectionState(
              status: RealtimeStatus.error,
              reconnectAttempt: _reconnectAttempt,
              errorMessage: 'فشل التحقق من قناة المحادثة الفورية',
            ),
          );
        },
      );

      final channel = client.privateChannel(
        channelName,
        authorizationDelegate: delegate,
        forceCreateNewInstance: forceRecreate,
      );
      _subscribedChannels[channelName] = channel;
      channel.subscribeIfNotUnsubscribed();
    } catch (_) {
      // Handled via connection state
    }
  }

  void _handleRawEvent(PusherChannelsReadEvent event) {
    final name = event.name;
    if (name.startsWith('pusher:') || name.startsWith('pusher_internal:')) {
      return;
    }

    final channelName = event.channelName ?? '';
    final payload = _parsePayload(event);
    if (payload == null) return;

    final lowerName = name.toLowerCase();
    if (lowerName == 'client-typing' ||
        lowerName == 'typing' ||
        lowerName.endsWith('.typing')) {
      final typingEvent = RealtimeTypingEvent(
        channelName: channelName,
        chatId: (payload['chat_id'] ?? '').toString(),
        isTyping: payload['is_typing'] != false,
        sender: payload['sender']?.toString(),
        senderName: (payload['sender_name'] ?? payload['name'])?.toString(),
      );
      if (!_typingController.isClosed) {
        _typingController.add(typingEvent);
      }
      return;
    }

    if (!_eventsController.isClosed) {
      _eventsController.add(
        RealtimeIncomingEvent(
          channelName: channelName,
          eventName: name,
          payload: payload,
        ),
      );
    }
  }

  Map<String, dynamic>? _parsePayload(PusherChannelsReadEvent event) {
    try {
      final map = event.tryGetDataAsMap();
      if (map != null) {
        return map.map((k, v) => MapEntry(k.toString(), v));
      }
      final raw = event.data;
      if (raw is String && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) {
          return decoded.map((k, v) => MapEntry(k.toString(), v));
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String _normalizePrivateName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.startsWith('private-') ? trimmed : 'private-$trimmed';
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _disposeClientOnly() async {
    await _lifecycleSub?.cancel();
    await _establishedSub?.cancel();
    await _eventsSub?.cancel();
    _lifecycleSub = null;
    _establishedSub = null;
    _eventsSub = null;
    _subscribedChannels.clear();

    final oldClient = _client;
    _client = null;
    if (oldClient != null && !oldClient.isDisposed) {
      try {
        await oldClient.disconnect();
      } catch (_) {}
      try {
        oldClient.dispose();
      } catch (_) {}
    }
  }

  void _emitState(RealtimeConnectionState state) {
    _currentState = state;
    if (!_connectionController.isClosed) {
      _connectionController.add(state);
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _tokenRefreshSub?.cancel();
    await _connectivitySub?.cancel();
    await disconnect();
    if (!_connectionController.isClosed) {
      await _connectionController.close();
    }
    if (!_reconnectedController.isClosed) {
      await _reconnectedController.close();
    }
    if (!_eventsController.isClosed) {
      await _eventsController.close();
    }
    if (!_typingController.isClosed) {
      await _typingController.close();
    }
  }
}

class _DynamicPrivateChannelAuthDelegate
    implements
        EndpointAuthorizableChannelAuthorizationDelegate<
          PrivateChannelAuthorizationData
        > {
  _DynamicPrivateChannelAuthDelegate({
    required this.authorizationEndpoint,
    required this.getToken,
    required this.refreshToken,
    required this.attemptedChannels,
    this.onAuthFailed,
  });

  final Uri authorizationEndpoint;
  final Future<String?> Function() getToken;
  final Future<String?> Function() refreshToken;
  final Set<String> attemptedChannels;

  @override
  final EndpointAuthFailedCallback? onAuthFailed;

  @override
  Future<PrivateChannelAuthorizationData> authorizationData(
    String socketId,
    String channelName,
  ) async {
    final token = await getToken();
    try {
      return await _authorize(socketId, channelName, token);
    } on EndpointAuthorizableChannelTokenAuthorizationException catch (e) {
      // Only attempt token refresh on 401, and at most once per channel
      if (e.response.statusCode == 401 &&
          !attemptedChannels.contains(channelName)) {
        attemptedChannels.add(channelName);
        final freshToken = await refreshToken();
        if (freshToken != null && freshToken.isNotEmpty) {
          return _authorize(socketId, channelName, freshToken);
        }
      }
      rethrow;
    }
  }

  Future<PrivateChannelAuthorizationData> _authorize(
    String socketId,
    String channelName,
    String? token,
  ) {
    final delegate =
        EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
          authorizationEndpoint: authorizationEndpoint,
          headers: {
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        );
    return delegate.authorizationData(socketId, channelName);
  }
}
