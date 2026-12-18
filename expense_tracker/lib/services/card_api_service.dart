import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modules/credit_card.dart';
import './auth_service.dart';

class SessionExpiredException implements Exception {
  const SessionExpiredException();
}

class CardApiService {
  final String baseUrl;
  final AuthService authService;

  CardApiService({required this.baseUrl, required this.authService});

  Future<Map<String, String>> _headers() async {
    final token = await authService.getAccessToken();

    if (token == null) {
      throw const SessionExpiredException();
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<CreditCard>> findAll() async {
    final response = await http.get(
      Uri.parse('$baseUrl/cards'),
      headers: await _headers(),
    );

    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Erro ao carregar cartões: '
        '${response.statusCode}',
      );
    }

    final data = jsonDecode(response.body) as List;

    return data.map((item) {
      return CreditCard.fromJson(item as Map<String, dynamic>);
    }).toList();
  }

  Future<CreditCard> create({
    required String name,
    required String lastFour,
    required String brand,
    required String creditLimit,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/cards'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'lastFour': lastFour,
        'brand': brand,
        'creditLimit': creditLimit,
      }),
    );

    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }

    if (response.statusCode != 201) {
      throw Exception(
        'Erro ao cadastrar cartão: '
        '${response.statusCode}',
      );
    }

    return CreditCard.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}
