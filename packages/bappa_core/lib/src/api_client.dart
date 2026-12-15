import 'dart:convert';

import 'package:http/http.dart' as http;

/// An error response from the API: `{"error": {"code": ..., "message": ...}}`.
class ApiException implements Exception {
  ApiException(this.status, this.code, this.message);

  final int status;
  final String code;
  final String message;

  bool get isUnauthorized => status == 401;

  @override
  String toString() => 'ApiException($status, $code): $message';
}

/// A raw JSON response, with headers for ETag handling.
class ApiResponse {
  ApiResponse(this.status, this.body, this.headers);

  final int status;
  final Object? body;
  final Map<String, String> headers;

  bool get notModified => status == 304;
  Map<String, dynamic> get json => body as Map<String, dynamic>;
}

/// Low-level JSON client for the BappaApp backend.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    this.token,
    this.deviceId,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  /// Bearer token sent with every request when set.
  String? token;

  /// Sent as X-Device-ID so feature-flag rollouts stay stable per device.
  String? deviceId;

  Uri uri(String path, [Map<String, String?> query = const {}]) {
    final q = {
      for (final e in query.entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    return Uri.parse('$baseUrl$path')
        .replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<ApiResponse> send(
    String method,
    String path, {
    Map<String, String?> query = const {},
    Object? body,
    Map<String, String> headers = const {},
  }) async {
    final req = http.Request(method, uri(path, query));
    req.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      'X-Device-ID': ?deviceId,
      ...headers,
    });
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    final res = await http.Response.fromStream(await _http.send(req));
    if (res.statusCode == 304) {
      return ApiResponse(304, null, res.headers);
    }
    final text = utf8.decode(res.bodyBytes);
    final decoded = text.isEmpty ? null : jsonDecode(text);
    if (res.statusCode >= 400) {
      final err = decoded is Map<String, dynamic> ? decoded['error'] : null;
      throw ApiException(
        res.statusCode,
        err is Map ? '${err['code']}' : 'http_${res.statusCode}',
        err is Map ? '${err['message']}' : 'request failed',
      );
    }
    return ApiResponse(res.statusCode, decoded, res.headers);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String?> query = const {},
  }) async => (await send('GET', path, query: query)).json;

  Future<Map<String, dynamic>> post(String path, [Object? body]) async =>
      (await send('POST', path, body: body ?? const {})).json;

  Future<Map<String, dynamic>> put(String path, Object body) async =>
      (await send('PUT', path, body: body)).json;

  void close() => _http.close();
}
