import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/secondary_auth_service.dart';
import '../models/staff_profile.dart';
import '../models/student_profile.dart';
import '../models/teacher_profile.dart';

abstract class PeopleRepository {
  /// [limit] bounds the initial page for list screens; omit for callers
  /// that need the full collection (dashboard counts, roster pickers).
  Stream<List<StudentProfile>> streamStudents({int? limit});
  Stream<List<TeacherProfile>> streamTeachers({int? limit});
  Stream<List<StaffProfile>> streamStaff({int? limit});
  Future<bool> studentCodeExists(String studentCode);
  Future<bool> employeeCodeExists(String employeeCode);
  Future<bool> staffCodeExists(String staffCode);
  Stream<List<StudentProfile>> streamBatchRoster(String batchId);
  Stream<StudentProfile?> streamStudent(String uid);
  Stream<TeacherProfile?> streamTeacher(String uid);
  Stream<StaffProfile?> streamStaffMember(String uid);

  Future<void> createStudent({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String studentCode,
    DateTime? dob,
    required String address,
    required String guardianName,
    required String guardianPhone,
  });

  Future<void> createTeacher({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String employeeCode,
    required String qualification,
    required String specialization,
    DateTime? joiningDate,
  });

  Future<void> createStaff({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String staffCode,
    required String designation,
    DateTime? joiningDate,
  });

  Future<void> updateStudentProfile(
    String uid, {
    required String name,
    required String phone,
    required String studentCode,
    required String address,
    required String guardianName,
    required String guardianPhone,
  });

  Future<void> updateTeacherProfile(
    String uid, {
    required String name,
    required String phone,
    required String employeeCode,
    required String qualification,
    required String specialization,
  });

  Future<void> updateStaffProfile(
    String uid, {
    required String name,
    required String phone,
    required String staffCode,
    required String designation,
  });

  Future<void> setStudentActive(String uid, bool active);
  Future<void> setTeacherActive(String uid, bool active);
  Future<void> setStaffActive(String uid, bool active);

  Future<void> assignStudentToBatch(String studentUid, String batchId);
  Future<void> removeStudentFromBatch(String studentUid, String batchId);

  Future<void> sendPasswordResetEmail(String email);
}

class FirestorePeopleRepository implements PeopleRepository {
  FirestorePeopleRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    SecondaryAuthService? secondaryAuthService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _secondaryAuthService = secondaryAuthService ?? SecondaryAuthService();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final SecondaryAuthService _secondaryAuthService;

  @override
  Stream<List<StudentProfile>> streamStudents({int? limit}) {
    Query<Map<String, dynamic>> query =
        _firestore.collection(FirestorePaths.students).orderBy('name');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(StudentProfile.fromDoc).toList());
  }

  @override
  Stream<List<TeacherProfile>> streamTeachers({int? limit}) {
    Query<Map<String, dynamic>> query =
        _firestore.collection(FirestorePaths.teachers).orderBy('name');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(TeacherProfile.fromDoc).toList());
  }

  @override
  Stream<List<StaffProfile>> streamStaff({int? limit}) {
    Query<Map<String, dynamic>> query =
        _firestore.collection(FirestorePaths.staff).orderBy('name');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(StaffProfile.fromDoc).toList());
  }

  @override
  Stream<List<StudentProfile>> streamBatchRoster(String batchId) {
    return _firestore
        .collection(FirestorePaths.students)
        .where('batchIds', arrayContains: batchId)
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.map(StudentProfile.fromDoc).toList());
  }

  @override
  Stream<StudentProfile?> streamStudent(String uid) {
    return _firestore
        .collection(FirestorePaths.students)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? StudentProfile.fromDoc(doc) : null);
  }

  @override
  Stream<TeacherProfile?> streamTeacher(String uid) {
    return _firestore
        .collection(FirestorePaths.teachers)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? TeacherProfile.fromDoc(doc) : null);
  }

  @override
  Stream<StaffProfile?> streamStaffMember(String uid) {
    return _firestore
        .collection(FirestorePaths.staff)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? StaffProfile.fromDoc(doc) : null);
  }

  @override
  Future<bool> studentCodeExists(String studentCode) async {
    final result = await _firestore
        .collection(FirestorePaths.students)
        .where('studentCode', isEqualTo: studentCode)
        .limit(1)
        .get();
    return result.docs.isNotEmpty;
  }

  @override
  Future<bool> employeeCodeExists(String employeeCode) async {
    final result = await _firestore
        .collection(FirestorePaths.teachers)
        .where('employeeCode', isEqualTo: employeeCode)
        .limit(1)
        .get();
    return result.docs.isNotEmpty;
  }

  @override
  Future<bool> staffCodeExists(String staffCode) async {
    final result = await _firestore
        .collection(FirestorePaths.staff)
        .where('staffCode', isEqualTo: staffCode)
        .limit(1)
        .get();
    return result.docs.isNotEmpty;
  }

  @override
  Future<void> createStudent({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String studentCode,
    DateTime? dob,
    required String address,
    required String guardianName,
    required String guardianPhone,
  }) async {
    final uid = await _secondaryAuthService.createUser(
      email: email,
      password: password,
    );

    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();

    batch.set(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'email': email,
      'phone': phone,
      'role': AppRoles.student,
      'status': AppUserStatus.active,
      'photoUrl': null,
      'createdAt': now,
      'updatedAt': now,
    });

    batch.set(_firestore.collection(FirestorePaths.students).doc(uid), {
      'name': name,
      'email': email,
      'phone': phone,
      'status': AppUserStatus.active,
      'studentCode': studentCode,
      'dob': dob != null ? Timestamp.fromDate(dob) : null,
      'address': address,
      'guardianName': guardianName,
      'guardianPhone': guardianPhone,
      'admissionDate': now,
      'batchIds': <String>[],
    });

    await batch.commit();
  }

  @override
  Future<void> createTeacher({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String employeeCode,
    required String qualification,
    required String specialization,
    DateTime? joiningDate,
  }) async {
    final uid = await _secondaryAuthService.createUser(
      email: email,
      password: password,
    );

    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();

    batch.set(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'email': email,
      'phone': phone,
      'role': AppRoles.teacher,
      'status': AppUserStatus.active,
      'photoUrl': null,
      'createdAt': now,
      'updatedAt': now,
    });

    batch.set(_firestore.collection(FirestorePaths.teachers).doc(uid), {
      'name': name,
      'email': email,
      'phone': phone,
      'status': AppUserStatus.active,
      'employeeCode': employeeCode,
      'qualification': qualification,
      'specialization': specialization,
      'joiningDate':
          joiningDate != null ? Timestamp.fromDate(joiningDate) : now,
    });

    await batch.commit();
  }

  @override
  Future<void> createStaff({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String staffCode,
    required String designation,
    DateTime? joiningDate,
  }) async {
    final uid = await _secondaryAuthService.createUser(
      email: email,
      password: password,
    );

    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();

    batch.set(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'email': email,
      'phone': phone,
      'role': AppRoles.staff,
      'status': AppUserStatus.active,
      'photoUrl': null,
      'createdAt': now,
      'updatedAt': now,
    });

    batch.set(_firestore.collection(FirestorePaths.staff).doc(uid), {
      'name': name,
      'email': email,
      'phone': phone,
      'status': AppUserStatus.active,
      'staffCode': staffCode,
      'designation': designation,
      'joiningDate': joiningDate != null ? Timestamp.fromDate(joiningDate) : now,
    });

    await batch.commit();
  }

  @override
  Future<void> updateStudentProfile(
    String uid, {
    required String name,
    required String phone,
    required String studentCode,
    required String address,
    required String guardianName,
    required String guardianPhone,
  }) async {
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.students).doc(uid), {
      'name': name,
      'phone': phone,
      'studentCode': studentCode,
      'address': address,
      'guardianName': guardianName,
      'guardianPhone': guardianPhone,
    });
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'phone': phone,
    });
    await batch.commit();
  }

  @override
  Future<void> updateTeacherProfile(
    String uid, {
    required String name,
    required String phone,
    required String employeeCode,
    required String qualification,
    required String specialization,
  }) async {
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.teachers).doc(uid), {
      'name': name,
      'phone': phone,
      'employeeCode': employeeCode,
      'qualification': qualification,
      'specialization': specialization,
    });
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'phone': phone,
    });
    await batch.commit();
  }

  @override
  Future<void> updateStaffProfile(
    String uid, {
    required String name,
    required String phone,
    required String staffCode,
    required String designation,
  }) async {
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.staff).doc(uid), {
      'name': name,
      'phone': phone,
      'staffCode': staffCode,
      'designation': designation,
    });
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'name': name,
      'phone': phone,
    });
    await batch.commit();
  }

  @override
  Future<void> setStudentActive(String uid, bool active) async {
    final status = active ? AppUserStatus.active : AppUserStatus.inactive;
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'status': status,
    });
    batch.update(_firestore.collection(FirestorePaths.students).doc(uid), {
      'status': status,
    });
    await batch.commit();
  }

  @override
  Future<void> setTeacherActive(String uid, bool active) async {
    final status = active ? AppUserStatus.active : AppUserStatus.inactive;
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'status': status,
    });
    batch.update(_firestore.collection(FirestorePaths.teachers).doc(uid), {
      'status': status,
    });
    await batch.commit();
  }

  @override
  Future<void> setStaffActive(String uid, bool active) async {
    final status = active ? AppUserStatus.active : AppUserStatus.inactive;
    final batch = _firestore.batch();
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'status': status,
    });
    batch.update(_firestore.collection(FirestorePaths.staff).doc(uid), {
      'status': status,
    });
    await batch.commit();
  }

  @override
  Future<void> assignStudentToBatch(String studentUid, String batchId) {
    return _firestore.collection(FirestorePaths.students).doc(studentUid).update({
      'batchIds': FieldValue.arrayUnion([batchId]),
    });
  }

  @override
  Future<void> removeStudentFromBatch(String studentUid, String batchId) {
    return _firestore.collection(FirestorePaths.students).doc(studentUid).update({
      'batchIds': FieldValue.arrayRemove([batchId]),
    });
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AppException(e.message ?? 'Could not send reset email.');
    }
  }
}
