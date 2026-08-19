import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads from `staff/{uid}`. Non-teaching staff (accountant, receptionist,
/// etc.) - see student_profile.dart for why display fields are denormalized
/// here from `users/{uid}`.
class StaffProfile {
  const StaffProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.status,
    required this.staffCode,
    required this.designation,
    required this.joiningDate,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String status;
  final String staffCode;
  final String designation;
  final DateTime? joiningDate;
  final String? photoUrl;

  factory StaffProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return StaffProfile(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      status: data['status'] as String? ?? 'active',
      staffCode: data['staffCode'] as String? ?? '',
      designation: data['designation'] as String? ?? '',
      joiningDate: (data['joiningDate'] as Timestamp?)?.toDate(),
      photoUrl: data['photoUrl'] as String?,
    );
  }
}
