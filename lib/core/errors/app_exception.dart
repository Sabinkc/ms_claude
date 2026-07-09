/// A user-facing error message surfaced from a repository call.
///
/// Screens catch this (not raw FirebaseException/etc.) and show [message]
/// directly - repositories are responsible for translating platform errors
/// into something a non-technical user can read.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
