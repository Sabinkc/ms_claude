import 'package:get_it/get_it.dart';

import '../../features/auth/repository/auth_repository.dart';
import '../../features/batches/repository/batch_repository.dart';
import '../../features/courses/repository/course_repository.dart';
import '../../features/people/repository/people_repository.dart';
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
}
