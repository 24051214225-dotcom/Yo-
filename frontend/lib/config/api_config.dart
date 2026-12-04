import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const _override = String.fromEnvironment('API_BASE_URL');
  static const androidEmulatorUrl = 'http://10.0.2.2:3000/api';
  static const localUrl = 'http://localhost:3000/api';

  static String get baseUrl {
    if (_override.isNotEmpty) {
      return _override;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return androidEmulatorUrl;
    }
    return localUrl;
  }
}
