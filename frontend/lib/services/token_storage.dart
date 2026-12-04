import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

class TokenStorage {
  static const _tokenKey = 'ayo_access_token';
  static const _userKey = 'ayo_user_profile';

  Future<String?> readToken() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_tokenKey);
  }

  Future<AuthSession?> readSession() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString(_tokenKey);
    final userData = preferences.getString(_userKey);
    if (token == null || userData == null) {
      await clear();
      return null;
    }

    try {
      final decoded = jsonDecode(userData);
      if (decoded is! Map<String, dynamic>) {
        await clear();
        return null;
      }
      return AuthSession(token: token, user: UserModel.fromJson(decoded));
    } on FormatException {
      await clear();
      return null;
    }
  }

  Future<void> saveSession(AuthSession session) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_tokenKey, session.token);
    await preferences.setString(_userKey, jsonEncode(session.user.toJson()));
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_tokenKey);
    await preferences.remove(_userKey);
  }
}
