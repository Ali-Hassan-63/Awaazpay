/// Domain exception. [key] is a localization key, so the UI can show it in
/// the user's language.
class AppException implements Exception {
  final String key;
  final Map<String, String> params;
  const AppException(this.key, [this.params = const {}]);
  @override
  String toString() => 'AppException($key)';
}
