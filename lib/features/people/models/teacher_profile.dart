import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads from `teachers/{uid}`. See student_profile.dart for why display
/// fields are denormalized here from `users/{uid}`.
class TeacherProfile {
  const TeacherProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.status,
    required this.employeeCode,
    required this.qualification,
    required this.specialization,
    required this.joiningDate,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String status;
  final String employeeCode;
  final String qualification;
  final String specialization;
  final DateTime? joiningDate;
  final String? photoUrl;

  factory TeacherProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return TeacherProfile(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      status: data['status'] as String? ?? 'active',
      employeeCode: data['employeeCode'] as String? ?? '',
      qualification: data['qualification'] as String? ?? '',
      specialization: data['specialization'] as String? ?? '',
      joiningDate: (data['joiningDate'] as Timestamp?)?.toDate(),
      photoUrl: data['photoUrl'] as String?,
    );
  }
}
