/// Shared `TextFormField` validators. Every admin/teacher/student form
/// reuses these instead of redefining its own `_required`/`_requiredNumber`
/// closures, so format rules (what counts as a valid email/phone/amount)
/// stay consistent app-wide and only need fixing in one place.
abstract final class Validators {
  static final RegExp _emailPattern =
      RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  static final RegExp _phoneDigitsPattern = RegExp(r'^\d{7,15}$');
  static final RegExp _nonDigits = RegExp(r'[\s\-()+]');

  static String? required(String? value, [String label = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? email(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return required ? 'Email is required' : null;
    if (!_emailPattern.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  static String? phone(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return required ? 'Phone number is required' : null;
    final digits = trimmed.replaceAll(_nonDigits, '');
    if (!_phoneDigitsPattern.hasMatch(digits)) return 'Enter a valid phone number';
    return null;
  }

  static String? positiveNumber(String? value, {String label = 'Value'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label is required';
    final parsed = num.tryParse(trimmed);
    if (parsed == null) return 'Enter a valid number';
    if (parsed <= 0) return '$label must be greater than 0';
    return null;
  }

  static String? positiveInt(String? value, {String label = 'Value'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label is required';
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return 'Enter a whole number';
    if (parsed <= 0) return '$label must be greater than 0';
    return null;
  }

  static String? url(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Link is required';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.isAbsolute || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return 'Enter a valid link (starting with http:// or https://)';
    }
    return null;
  }

  static String? minLength(String? value, int length, {String label = 'This field'}) {
    if (value == null || value.length < length) {
      return '$label must be at least $length characters';
    }
    return null;
  }
}
