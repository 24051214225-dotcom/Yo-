class ApiConfig {
  ApiConfig._();

  static const _override = String.fromEnvironment('API_BASE_URL');
  static const localUrl = 'http://172.20.10.8:3000/api';

  static String get baseUrl {
    if (_override.isNotEmpty) {
      return _override;
    }
    return localUrl;
  }
}
