import '../models/user_model.dart';
import 'api_client.dart';

class UserService {
  final _client = ApiClient.instance;

  Future<UserModel> updateProfile({
    required int userId,
    required String name,
    required String phone,
  }) async {
    final response = await _client.put(
      'users/$userId',
      authenticated: true,
      body: {'name': name, 'phone': phone},
    );
    final user = response['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException('Respons profil dari server tidak valid.');
    }
    return UserModel.fromJson(user);
  }

  Future<void> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    await _client.put(
      'users/$userId/password',
      authenticated: true,
      body: {'old_password': oldPassword, 'new_password': newPassword},
    );
  }
}
