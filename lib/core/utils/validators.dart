/// Rules mirror the backend's validation constraints in the OpenAPI spec.
class Validators {
  const Validators._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phone = RegExp(r'^[+0-9\s-]{7,30}$');

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(s)) return 'Enter a valid email';
    return null;
  }

  /// Backend ContactInfoRequest: 7-30 chars of digits, spaces, '+', '-'.
  static String? phone(
    String? v, {
    bool required = false,
    String emptyMessage = 'Enter a phone number',
    String invalidMessage = 'Enter a valid phone number',
  }) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return required ? emptyMessage : null;
    if (!_phone.hasMatch(s)) return invalidMessage;
    return null;
  }

  /// Backend: 8 to 50 characters.
  static String? password(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Enter a password';
    if (s.length < 8) return 'Use at least 8 characters';
    if (s.length > 50) return 'Use at most 50 characters';
    return null;
  }

  static String? loginPassword(String? v) =>
      (v == null || v.isEmpty) ? 'Enter your password' : null;

  /// Backend: 2 to 100 characters.
  static String? fullName(String? v) {
    final s = v?.trim() ?? '';
    if (s.length < 2) return 'Enter your full name';
    if (s.length > 100) return 'Name is too long';
    return null;
  }

  static String? required(String? v, [String message = 'This field is required']) =>
      (v == null || v.trim().isEmpty) ? message : null;
}
