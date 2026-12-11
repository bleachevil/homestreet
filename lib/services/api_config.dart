/// API base URL — override at build time: --dart-define=API_BASE=https://your-run.app
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'http://127.0.0.1:8080',
  );
}