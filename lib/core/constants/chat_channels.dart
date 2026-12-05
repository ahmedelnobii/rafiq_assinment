import 'package:flutter/material.dart';

enum ChatChannelType {
  support('support', 'الدعم', Icons.support_agent_rounded, false),
  medical('medical', 'طبي', Icons.medical_services_rounded, true),
  pharmacy('pharmacy', 'صيدلية', Icons.local_pharmacy_rounded, true),
  hotels('hotels', 'فنادق', Icons.hotel_rounded, true),
  flights('flights', 'طيران', Icons.flight_rounded, true),
  cars('cars', 'سيارات', Icons.directions_car_rounded, true),
  realEstate('real_estate', 'عقارات', Icons.home_work_rounded, true);

  const ChatChannelType(
    this.key,
    this.labelAr,
    this.icon,
    this.requiresProviderId,
  );

  final String key;
  final String labelAr;
  final IconData icon;
  final bool requiresProviderId;

  static ChatChannelType fromKey(String? key) {
    final normalized = (key ?? '').toLowerCase().trim();
    if (normalized == 'car' || normalized == 'car_rental') {
      return ChatChannelType.cars;
    }
    return ChatChannelType.values.firstWhere(
      (e) => e.key == normalized,
      orElse: () => ChatChannelType.support,
    );
  }
}
