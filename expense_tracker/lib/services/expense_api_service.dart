import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class ExpenseSessionExpiredException implements Exception {
  const ExpenseSessionExpiredException();

  @override
  String toString() => 'Sua sessão expirou. Faça login novamente.';
}

class ExpensesApiService {
  final String baseUrl;
  final AuthService authService;

  ExpensesApiService({required this.baseUrl, required this.authService});

  Uri get _url =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/expenses');

  // ==========================================
  // AUTENTICAÇÃO
  // ==========================================

  Future<Map<String, String>> _headers() async {
    final token = await authService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw const ExpenseSessionExpiredException();
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ==========================================
  // TRATAMENTO DAS REQUISIÇÕES
  // ==========================================

  Future<http.Response> _request(Future<http.Response> Function() send) async {
    try {
      final response = await send().timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        throw const ExpenseSessionExpiredException();
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }

      String message = 'Erro HTTP ${response.statusCode}';

      try {
        final body = jsonDecode(response.body);

        if (body is Map && body['message'] != null) {
          final detail = body['message'];

          message += ': ${detail is List ? detail.join('\n') : detail}';
        }
      } on FormatException {
        // Resposta não JSON.
      }

      throw Exception(message);
    } on TimeoutException {
      throw Exception(
        'Tempo de espera excedido. Confira a lista '
        'antes de repetir um cadastro.',
      );
    } on http.ClientException {
      throw Exception(
        'Não foi possível conectar a $baseUrl. '
        'Verifique o servidor e a rede.',
      );
    }
  }

  // ==========================================
  // CADASTRAR DESPESA
  // ==========================================

  Future<Map<String, dynamic>> createExpense({
    required String title,
    required String amount,
    required String category,
    required String date,
  }) async {
    final response = await _request(
      () async => http.post(
        _url,
        headers: await _headers(),
        body: jsonEncode({
          'title': title,
          'amount': amount,
          'category': category,
          'date': date,
        }),
      ),
    );

    final data = jsonDecode(response.body);

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Resposta de cadastro inválida.');
    }

    return data;
  }

  // ==========================================
  // CARREGAR DESPESAS
  // ==========================================

  Future<List<Map<String, dynamic>>> findAll() async {
    final response = await _request(
      () async => http.get(_url, headers: await _headers()),
    );

    final data = jsonDecode(response.body);

    if (data is! List) {
      throw const FormatException('Lista de despesas inválida.');
    }

    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Registro inválido.');
      }

      return item;
    }).toList();
  }

  // ==========================================
  // EXCLUIR DESPESA
  // ==========================================

  Future<void> deleteExpense(String id) async {
    await _request(
      () async => http.delete(
        _url.replace(pathSegments: [..._url.pathSegments, id]),
        headers: await _headers(),
      ),
    );
  }
}
