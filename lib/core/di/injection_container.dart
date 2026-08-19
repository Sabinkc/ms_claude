import 'package:get_it/get_it.dart';

import '../../features/assignments/repository/assignment_repository.dart';
import '../../features/attendance/repository/attendance_repository.dart';
import '../../features/auth/repository/auth_repository.dart';
import '../../features/batches/repository/batch_repository.dart';
import '../../features/class_updates/repository/class_update_repository.dart';
import '../../features/courses/repository/course_repository.dart';
import '../../features/expenses/repository/expense_repository.dart';
import '../../features/fees/repository/fee_repository.dart';
import '../../features/live_classes/repository/live_class_repository.dart';
import '../../features/materials/repository/material_repository.dart';
import '../../features/notices/repository/notice_repository.dart';
import '../../features/people/repository/people_repository.dart';
import '../../features/profile/repository/profile_repository.dart';
import '../../features/salary/repository/salary_repository.dart';
import '../services/cloudinary_service.dart';
import '../services/secondary_auth_service.dart';

/// Global service locator for stateless services/repositories. ChangeNotifier
/// state (AuthProvider, etc.) is wired separately via package:provider in
/// app.dart - get_it is only for the plain, swappable/mockable data layer.
final GetIt sl = GetIt.instance;

void setupServiceLocator() {
  sl.registerLazySingleton<SecondaryAuthService>(() => SecondaryAuthService());
  sl.registerLazySingleton<CloudinaryService>(() => const CloudinaryService());

  sl.registerLazySingleton<AuthRepository>(() => FirebaseAuthRepository());
  sl.registerLazySingleton<PeopleRepository>(
    () => FirestorePeopleRepository(secondaryAuthService: sl()),
  );
  sl.registerLazySingleton<CourseRepository>(() => FirestoreCourseRepository());
  sl.registerLazySingleton<BatchRepository>(() => FirestoreBatchRepository());
  sl.registerLazySingleton<AttendanceRepository>(() => FirestoreAttendanceRepository());
  sl.registerLazySingleton<NoticeRepository>(() => FirestoreNoticeRepository());
  sl.registerLazySingleton<MaterialRepository>(() => FirestoreMaterialRepository());
  sl.registerLazySingleton<AssignmentRepository>(() => FirestoreAssignmentRepository());
  sl.registerLazySingleton<FeeRepository>(() => FirestoreFeeRepository());
  sl.registerLazySingleton<ProfileRepository>(() => FirestoreProfileRepository());
  sl.registerLazySingleton<LiveClassRepository>(() => FirestoreLiveClassRepository());
  sl.registerLazySingleton<ClassUpdateRepository>(() => FirestoreClassUpdateRepository());
  sl.registerLazySingleton<SalaryRepository>(() => FirestoreSalaryRepository());
  sl.registerLazySingleton<ExpenseRepository>(() => FirestoreExpenseRepository());
}
