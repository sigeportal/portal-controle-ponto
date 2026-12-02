import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, dynamic>? body;

  ApiException({
    required this.statusCode,
    required this.message,
    this.body,
  });

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _token;

  static String get defaultBaseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) return envUrl.replaceAll(RegExp(r'/$'), '');
    if (kIsWeb) {
      return kDebugMode ? 'http://localhost:8080' : '';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  String get baseUrl => defaultBaseUrl;

  void setToken(String? token) {
    _token = token;
  }

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final raw = '$baseUrl$normalizedPath';
    final uri = Uri.parse(raw.isEmpty ? normalizedPath : raw);
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    final headers = <String, String>{};
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await _client.get(_buildUri(path, query), headers: _headers(jsonBody: false));
    return _decodeResponse(res);
  }

  Future<String> getText(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await _client.get(_buildUri(path, query), headers: _headers(jsonBody: false));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return utf8.decode(res.bodyBytes);
    }
    _throwError(res);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.post(
      _buildUri(path),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return _decodeResponse(res);
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.put(
      _buildUri(path),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return _decodeResponse(res);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final res = await _client.delete(
      _buildUri(path),
      headers: _headers(jsonBody: false),
    );
    return _decodeResponse(res);
  }

  Map<String, dynamic> _decodeResponse(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.bodyBytes.isEmpty) return {};
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded};
    }
    _throwError(res);
  }

  Never _throwError(http.Response res) {
    Map<String, dynamic>? body;
    String message = 'Erro na comunicação com o servidor (${res.statusCode}).';
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        body = decoded;
        if (decoded['error'] is String) {
          message = decoded['error'] as String;
        }
      }
    } catch (_) {
      // ignore parse errors
    }
    throw ApiException(
      statusCode: res.statusCode,
      message: message,
      body: body,
    );
  }
}
