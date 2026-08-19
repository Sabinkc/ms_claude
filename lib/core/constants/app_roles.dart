/// The three account roles. Matches the `role` string stored on `users/{uid}`.
abstract final class AppRoles {
  static const String student = 'student';
  static const String teacher = 'teacher';
  static const String admin = 'admin';
  static const String staff = 'staff';
}

/// Matches the `status` string stored on `users/{uid}`.
abstract final class AppUserStatus {
  static const String active = 'active';
  static const String inactive = 'inactive';
}
