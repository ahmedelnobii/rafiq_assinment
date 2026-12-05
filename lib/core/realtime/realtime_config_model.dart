import 'package:equatable/equatable.dart';

class RealtimeConfigModel extends Equatable {
  const RealtimeConfigModel({
    required this.key,
    required this.host,
    required this.port,
    required this.scheme,
    required this.authEndpoint,
  });

  factory RealtimeConfigModel.fromJson(Map<String, dynamic> json) {
    return RealtimeConfigModel(
      key: (json['key'] ?? '').toString(),
      host: (json['host'] ?? '').toString(),
      port: json['port'] is int
          ? json['port'] as int
          : int.tryParse((json['port'] ?? '443').toString()) ?? 443,
      scheme: (json['scheme'] ?? 'wss').toString(),
      authEndpoint: (json['auth_endpoint'] ?? '').toString(),
    );
  }

  final String key;
  final String host;
  final int port;
  final String scheme;
  final String authEndpoint;

  bool get isValid =>
      key.isNotEmpty && host.isNotEmpty && authEndpoint.isNotEmpty;

  @override
  List<Object?> get props => [key, host, port, scheme, authEndpoint];
}
