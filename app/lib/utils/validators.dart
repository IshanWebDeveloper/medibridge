// Form validators. Each returns an error message, or null when the value is
// fine (that is what `TextFormField.validator` expects).

String? validateRequired(String? value, String label) {
  if (value == null || value.trim().isEmpty) return 'Enter $label';
  return null;
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email';
  final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!pattern.hasMatch(email)) return 'Enter a valid email address';
  return null;
}

String? validatePassword(String? value) {
  if (value == null || value.isEmpty) return 'Enter your password';
  if (value.length < 6) return 'Use at least 6 characters';
  return null;
}

String? validateTimes(List<String>? times) {
  if (times == null || times.isEmpty) return 'Add at least one time';
  return null;
}

String? validateDate(DateTime? value) {
  if (value == null) return 'Choose a date';
  return null;
}
