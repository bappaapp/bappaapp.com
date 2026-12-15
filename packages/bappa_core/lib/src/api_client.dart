import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// An error response from the API: `{"error": {"code": ..., "message": ...}}`.
class ApiException implements Exception {
  ApiException(this.status, this.code, this.message, {this.fields = const {}});

  final int status;
  final String code;
  final String message;

  /// Per-field error codes from a 422 (`required`, `invalid`, `too_long`).
  final Map<String, String> fields;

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
    _throwIfError(res.statusCode, decoded);
    return ApiResponse(res.statusCode, decoded, res.headers);
  }

  void _throwIfError(int status, Object? decoded) {
    if (status < 400) return;
    final body = decoded is Map<String, dynamic> ? decoded : const {};
    final err = body['error'];
    final fields = body['fields'];
    throw ApiException(
      status,
      err is Map ? '${err['code']}' : 'http_$status',
      err is Map ? '${err['message']}' : 'request failed',
      fields: fields is Map
          ? fields.map((k, v) => MapEntry('$k', '$v'))
          : const {},
    );
  }

  /// Downloads raw bytes, for example a photo. Returns null on 404.
  Future<Uint8List?> getBytes(String path) async {
    final res = await _http.get(
      uri(path),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 404) return null;
    if (res.statusCode >= 400) {
      _throwIfError(res.statusCode, _tryJson(res.bodyBytes));
    }
    return res.bodyBytes;
  }

  /// Uploads raw bytes as the request body.
  Future<Map<String, dynamic>> putBytes(
    String path,
    List<int> bytes,
    String contentType,
  ) async {
    final res = await _http.put(
      uri(path),
      body: bytes,
      headers: {
        'Content-Type': contentType,
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    final decoded = _tryJson(res.bodyBytes);
    _throwIfError(res.statusCode, decoded);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }

  static Object? _tryJson(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String?> query = const {},
  }) async => (await send('GET', path, query: query)).json;

  Future<Map<String, dynamic>> post(String path, [Object? body]) async =>
      (await send('POST', path, body: body ?? const {})).json;

  Future<Map<String, dynamic>> put(String path, Object body) async =>
      (await send('PUT', path, body: body)).json;

  Future<void> delete(String path) => send('DELETE', path);

  void close() => _http.close();
}
