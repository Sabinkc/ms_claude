/// Third-party service config that isn't sensitive enough to need secure
/// storage (Cloudinary unsigned presets are meant to be embedded client-side).
abstract final class AppConfig {
  static const String cloudinaryCloudName = 'diu0dlyft';
  static const String cloudinaryUploadPreset = 'institute_management';
}
