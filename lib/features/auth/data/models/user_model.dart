import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    this.dateOfBirth,
    this.gender,
    this.nationality,
    this.city,
    this.avatarUrl,
    this.bookingsCount,
    this.appointmentsCount,
    this.favoritesCount,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      phone: (json['phone'] ?? json['phone_number'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      dateOfBirth: json['date_of_birth']?.toString(),
      gender: json['gender']?.toString(),
      nationality: json['nationality']?.toString(),
      city: (json['city'] ?? json['location'])?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      bookingsCount: _parseInt(json['bookings_count']),
      appointmentsCount: _parseInt(json['appointments_count']),
      favoritesCount: _parseInt(json['favorites_count']),
    );
  }

  final String id;
  final String fullName;
  final String phone;
  final String email;
  final String? dateOfBirth;
  final String? gender;
  final String? nationality;
  final String? city;
  final String? avatarUrl;
  final int? bookingsCount;
  final int? appointmentsCount;
  final int? favoritesCount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'date_of_birth': dateOfBirth,
        'gender': gender,
        'nationality': nationality,
        'city': city,
        'avatar_url': avatarUrl,
        'bookings_count': bookingsCount,
        'appointments_count': appointmentsCount,
        'favorites_count': favoritesCount,
      };

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        phone,
        email,
        dateOfBirth,
        gender,
        nationality,
        city,
        avatarUrl,
        bookingsCount,
        appointmentsCount,
        favoritesCount,
      ];
}
