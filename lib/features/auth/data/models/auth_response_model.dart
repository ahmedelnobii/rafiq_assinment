import 'package:equatable/equatable.dart';

import 'user_model.dart';

class AuthResponseModel extends Equatable {
  const AuthResponseModel({
    required this.token,
    required this.userId,
    required this.user,
    this.message,
  });

  factory AuthResponseModel.fromJson(
    Map<String, dynamic> data, {
    String? message,
  }) {
    final rawUser = data['user'];
    final userMap = rawUser is Map<String, dynamic>
        ? rawUser
        : <String, dynamic>{
            'id': data['user_id'] ?? '',
          };
    final user = UserModel.fromJson(userMap);
    return AuthResponseModel(
      token: (data['token'] ?? '').toString(),
      userId: (data['user_id'] ?? user.id).toString(),
      user: user,
      message: message,
    );
  }

  final String token;
  final String userId;
  final UserModel user;
  final String? message;

  @override
  List<Object?> get props => [token, userId, user, message];
}
