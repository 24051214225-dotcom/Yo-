import '../models/user_model.dart';
import 'api_client.dart';

class AuthService {
  final _client = ApiClient.instance;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      'auth/login',
      body: {'email': email, 'password': password},
    );
    return _saveResponse(response);
  }

  Future<AuthSession> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _client.post(
      'auth/register',
      body: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
      },
    );
    return _saveResponse(response);
  }

  Future<AuthSession?> restoreSession() => _client.tokenStorage.readSession();

  Future<void> persistSession(AuthSession session) =>
      _client.tokenStorage.saveSession(session);

  Future<void> logout() => _client.tokenStorage.clear();

  Future<AuthSession> _saveResponse(Map<String, dynamic> response) async {
    final token = response['token'];
    final userData = response['user'];
    if (token is! String || userData is! Map<String, dynamic>) {
      throw const FormatException('Respons autentikasi tidak valid.');
    }

    final session = AuthSession(
      token: token,
      user: UserModel.fromJson(userData),
    );
    await _client.tokenStorage.saveSession(session);
    return session;
  }
}
