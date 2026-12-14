import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient._();

  static final instance = ApiClient._();
  final _httpClient = http.Client();
  final tokenStorage = TokenStorage();

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String> query = const {},
    bool authenticated = false,
  }) async {
    final uri = _uri(path, query);
    final headers = await _headers(authenticated);
    return _request(() => _httpClient.get(uri, headers: headers));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final uri = _uri(path, const {});
    final headers = await _headers(authenticated);
    return _request(
      () => _httpClient.post(uri, headers: headers, body: jsonEncode(body)),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final uri = _uri(path, const {});
    final headers = await _headers(authenticated);
    return _request(
      () => _httpClient.patch(uri, headers: headers, body: jsonEncode(body)),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final uri = _uri(path, const {});
    final headers = await _headers(authenticated);
    return _request(
      () => _httpClient.put(uri, headers: headers, body: jsonEncode(body)),
    );
  }

  Uri _uri(String path, Map<String, String> query) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    return Uri.parse('$base/$path')
        .replace(queryParameters: query.isEmpty ? null : query);
  }

  Future<Map<String, String>> _headers(bool authenticated) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (authenticated) {
      final token = await tokenStorage.readToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> _request(
    Future<http.Response> Function() request,
  ) async {
    late final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
      );
    }

    dynamic decoded;
    try {
      decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('Respons server bukan JSON yang valid.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? (decoded['error'] is Map<String, dynamic>
                ? decoded['error']['message'] as String?
                : decoded['message'] as String?)
          : null;
      throw ApiException(
        message ?? 'Permintaan gagal. Silakan coba kembali.',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Format respons server tidak sesuai.');
    }
    return decoded;
  }
}
