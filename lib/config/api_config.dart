class ApiConfig {
  // Set at build/run time:
  // flutter run --dart-define=BMP_API_BASE_URL=https://api.example.com
  static const baseUrl = String.fromEnvironment(
    'BMP_API_BASE_URL',
    defaultValue: '',
  );

  static bool get isConfigured => baseUrl.trim().isNotEmpty;
}
