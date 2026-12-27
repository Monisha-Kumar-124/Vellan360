import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? details;

  ApiException(this.message, {this.statusCode, this.details});

  @override
  String toString() => message;
}

/// Thin HTTP client for the Vellan360 Flask REST API.
class ApiClient {
  String baseUrl;
  String? token;

  ApiClient({required this.baseUrl, this.token});

  String get _cleanBase => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  Map<String, String> _headers({bool jsonBody = true}) {
    final headers = <String, String>{};
    if (jsonBody) headers['Content-Type'] = 'application/json';
    if (token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_cleanBase$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      final resp = await http
          .get(_uri(path, query), headers: _headers(jsonBody: false))
          .timeout(timeout);
      return _decode(resp);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to reach server: $e');
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      final resp = await http
          .post(
            _uri(path),
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(timeout);
      return _decode(resp);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to reach server: $e');
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final resp = await http
          .put(
            _uri(path),
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(const Duration(seconds: 10));
      return _decode(resp);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to reach server: $e');
    }
  }

  Future<Map<String, dynamic>> patch(String path) async {
    try {
      final resp = await http
          .patch(_uri(path), headers: _headers(jsonBody: false))
          .timeout(const Duration(seconds: 8));
      return _decode(resp);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to reach server: $e');
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final resp = await http
          .delete(_uri(path), headers: _headers(jsonBody: false))
          .timeout(const Duration(seconds: 8));
      return _decode(resp);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to reach server: $e');
    }
  }

  Future<Map<String, dynamic>> postMultipartDisease({
    required String crop,
    required List<String> symptoms,
    required String language,
    List<int>? imageBytes,
    String? filename,
  }) async {
    try {
      final req = http.MultipartRequest('POST', _uri('/api/diseases/diagnose'));
      if (token != null && token!.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }
      req.fields['crop'] = crop;
      req.fields['symptoms'] = symptoms.join(',');
      req.fields['language'] = language;
      if (imageBytes != null && filename != null) {
        req.files.add(
          http.MultipartFile.fromBytes('image', imageBytes, filename: filename),
        );
      }
      final streamed = await req.send().timeout(const Duration(seconds: 15));
      final resp = await http.Response.fromStream(streamed);
      return _decode(resp);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to upload request: $e');
    }
  }

  Future<bool> checkHealth() async {
    try {
      final data = await get('/api/health', timeout: const Duration(seconds: 3));
      return data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _decode(http.Response resp) {
    Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Unexpected server response (HTTP ${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
    if (resp.statusCode >= 400) {
      throw ApiException(
        (json['error'] ?? 'Request failed (HTTP ${resp.statusCode})').toString(),
        statusCode: resp.statusCode,
        details: json['details'] is Map<String, dynamic>
            ? json['details'] as Map<String, dynamic>
            : null,
      );
    }
    return json;
  }
}
