import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads from `students/{uid}`. Carries a few fields (name/email/phone/status)
/// denormalized from `users/{uid}` purely so the admin list screen can stream
/// a single collection instead of joining two - a deliberate shortcut for the
/// 3-day build (see project memory "three-day-mvp-scope"). `users/{uid}`
/// stays the source of truth for auth/session/rules; repository writes keep
/// both in sync.
class StudentProfile {
  const StudentProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.status,
    required this.studentCode,
    required this.dob,
    required this.address,
    required this.guardianName,
    required this.guardianPhone,
    required this.admissionDate,
    required this.batchIds,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String status;
  final String studentCode;
  final DateTime? dob;
  final String address;
  final String guardianName;
  final String guardianPhone;
  final DateTime? admissionDate;
  final List<String> batchIds;
  final String? photoUrl;

  factory StudentProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return StudentProfile(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      status: data['status'] as String? ?? 'active',
      studentCode: data['studentCode'] as String? ?? '',
      dob: (data['dob'] as Timestamp?)?.toDate(),
      address: data['address'] as String? ?? '',
      guardianName: data['guardianName'] as String? ?? '',
      guardianPhone: data['guardianPhone'] as String? ?? '',
      admissionDate: (data['admissionDate'] as Timestamp?)?.toDate(),
      batchIds: List<String>.from(data['batchIds'] as List? ?? const []),
      photoUrl: data['photoUrl'] as String?,
    );
  }
}
