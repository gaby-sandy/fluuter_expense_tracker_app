import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  bool _allowDevToken = true;

  final String baseUrl;

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AuthService({required this.baseUrl});

  Future<void> login({required String email, required String password}) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 401) {
      throw Exception('E-mail ou senha inválidos.');
    }

    if (response.statusCode != 200) {
      throw Exception('Erro no login: ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final token = data['accessToken'];

    if (token is! String || token.isEmpty) {
      throw Exception('Token não recebido.');
    }

    await _storage.write(key: 'access_token', value: token);
  }

  Future<String?> getAccessToken() async {
    final storedToken = await _storage.read(key: 'access_token');

    if (storedToken != null && storedToken.isNotEmpty) {
      return storedToken;
    }

    const devToken = String.fromEnvironment('DEV_ACCESS_TOKEN');

    if (kDebugMode && _allowDevToken && devToken.isNotEmpty) {
      return devToken;
    }

    return null;
  }

  Future<Map<String, String>> getHeaders() async {
    final token = await getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Usuário não autenticado.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<bool> isAuthenticated() async {
    final token = await getAccessToken();

    if (token == null || token.isEmpty) {
      return false;
    }

    final response = await http
        .get(Uri.parse('$baseUrl/cards'), headers: await getHeaders())
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 401) {
      await clearSession();
      return false;
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Erro ao verificar sessão: '
        '${response.statusCode}',
      );
    }

    return true;
  }

  Future<void> clearSession() async {
    _allowDevToken = false;

    await _storage.delete(key: 'access_token');
  }

  Future<void> logout() async {
    try {
      final token = await getAccessToken();

      if (token != null) {
        await http
            .post(
              Uri.parse('$baseUrl/auth/logout'),
              headers: await getHeaders(),
            )
            .timeout(const Duration(seconds: 10));
      }
    } finally {
      await clearSession();
    }
  }
}
