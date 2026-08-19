import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_roles.dart';

/// Mirrors a `users/{uid}` Firestore document. Doubles as both the data model
/// and the domain entity - see project memory "three-day-mvp-scope" for why
/// the full Clean Architecture entity/model split was dropped for this build.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String status;
  final String? photoUrl;

  bool get isStudent => role == AppRoles.student;
  bool get isTeacher => role == AppRoles.teacher;
  bool get isAdmin => role == AppRoles.admin;
  bool get isStaff => role == AppRoles.staff;
  bool get isActive => status == AppUserStatus.active;

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return AppUser(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      role: data['role'] as String? ?? AppRoles.student,
      status: data['status'] as String? ?? AppUserStatus.active,
      photoUrl: data['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
      'photoUrl': photoUrl,
    };
  }
}
