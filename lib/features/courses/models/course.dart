import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class FeeType {
  static const String oneTime = 'one_time';
  static const String monthly = 'monthly';
  static const String installment = 'installment';

  static const List<String> all = [oneTime, monthly, installment];

  static String label(String value) {
    switch (value) {
      case monthly:
        return 'Monthly';
      case installment:
        return 'Installment';
      case oneTime:
      default:
        return 'One-time';
    }
  }
}

class Course {
  const Course({
    required this.id,
    required this.name,
    required this.description,
    required this.durationWeeks,
    required this.feeAmount,
    required this.feeType,
    required this.isActive,
  });

  final String id;
  final String name;
  final String description;
  final int durationWeeks;
  final double feeAmount;
  final String feeType;
  final bool isActive;

  factory Course.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Course(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      durationWeeks: (data['durationWeeks'] as num?)?.toInt() ?? 0,
      feeAmount: (data['feeAmount'] as num?)?.toDouble() ?? 0,
      feeType: data['feeType'] as String? ?? FeeType.oneTime,
      isActive: data['isActive'] as bool? ?? true,
    );
  }
}
