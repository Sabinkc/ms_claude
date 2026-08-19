import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/constants/firestore_paths.dart';

/// Self-service updates to the *currently logged-in* user's own account -
/// distinct from PeopleRepository, which is admin-only CRUD over other
/// users. Writes cascade from users/{uid} (source of truth) to the
/// role-specific students/{uid} or teachers/{uid} doc, mirroring the same
/// denormalization PeopleRepository already maintains.
abstract class ProfileRepository {
  Future<void> updateBasicInfo({
    required String uid,
    required String role,
    required String name,
    required String phone,
  });

  Future<void> updatePhoto({
    required String uid,
    required String role,
    required String photoUrl,
  });
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _roleDoc(String uid, String role) {
    final collection = switch (role) {
      AppRoles.student => FirestorePaths.students,
      AppRoles.staff => FirestorePaths.staff,
      _ => FirestorePaths.teachers,
    };
    return _firestore.collection(collection).doc(uid);
  }

  @override
  Future<void> updateBasicInfo({
    required String uid,
    required String role,
    required String name,
    required String phone,
  }) async {
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'phone': phone,
    });
    if (role != AppRoles.admin) {
      batch.update(_roleDoc(uid, role), {'name': name, 'phone': phone});
    }
    await batch.commit();
  }

  @override
  Future<void> updatePhoto({
    required String uid,
    required String role,
    required String photoUrl,
  }) async {
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'photoUrl': photoUrl,
    });
    if (role != AppRoles.admin) {
      batch.update(_roleDoc(uid, role), {'photoUrl': photoUrl});
    }
    await batch.commit();
  }
}
