import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/strings.dart';

/// Error thrown for every failed API call. Carries the backend's stable
/// `error` key plus a human-readable (already localized) message.
class ApiException implements Exception {
  ApiException(this.errorKey, this.message, {this.statusCode});

  /// Stable machine-readable key, e.g. `appointment.conflict`.
  final String errorKey;

  /// Message suitable for display.
  final String message;

  final int? statusCode;

  bool get isConnectionError => errorKey == 'connection.error';

  @override
  String toString() => message;
}

/// Thin HTTP wrapper around the DentalDesk REST API.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 20);

  Uri _uri(String baseUrl, String path, [Map<String, String>? query]) {
    var base = baseUrl.trim();
    if (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Map<String, String> _jsonHeaders() => {
        'Content-Type': 'application/json',
        'Accept-Language': 'fa',
      };

  Map<String, dynamic> _errorBody(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return {};
  }

  Never _throwFor(http.Response response) {
    final body = _errorBody(response);
    final errorKey = body['error'] as String? ?? 'http.${response.statusCode}';
    var message = body['message'] as String?;
    message ??= response.statusCode >= 500 ? S.serverError : S.unknownError;
    throw ApiException(errorKey, message, statusCode: response.statusCode);
  }

  Future<Map<String, dynamic>> getJson(
    String baseUrl,
    String path, {
    Map<String, String>? query,
  }) async {
    try {
      final response = await _client
          .get(_uri(baseUrl, path, query), headers: _jsonHeaders())
          .timeout(_timeout);
      if (response.statusCode >= 400) {
        _throwFor(response);
      }
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  /// GET endpoints that return a JSON array.
  Future<List<dynamic>> getJsonList(
    String baseUrl,
    String path, {
    Map<String, String>? query,
  }) async {
    try {
      final response = await _client
          .get(_uri(baseUrl, path, query), headers: _jsonHeaders())
          .timeout(_timeout);
      if (response.statusCode >= 400) {
        _throwFor(response);
      }
      return jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  Future<dynamic> _send(
    http.BaseRequest request, {
    Duration? timeout,
  }) async {
    final streamed = await _client.send(request).timeout(timeout ?? _timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode >= 400) {
      _throwFor(response);
    }
    if (response.body.isEmpty) {
      return null;
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// Posts a JSON body and returns the decoded JSON response. The
  /// body is usually a JSON object, but list bodies (e.g. adding
  /// several teeth at once) are supported too.
  Future<Map<String, dynamic>> postJson(
    String baseUrl,
    String path,
    Object body, {
    Duration? timeout,
  }) async {
    try {
      final decoded = await _send(
        http.Request('POST', _uri(baseUrl, path))
          ..headers.addAll(_jsonHeaders())
          ..body = jsonEncode(body),
        timeout: timeout,
      );
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  /// Posts a JSON body whose response is a JSON **array** (e.g. the
  /// teeth list returned after adding teeth to a session).
  Future<List<dynamic>> postJsonList(
    String baseUrl,
    String path,
    Object body,
  ) async {
    try {
      final decoded = await _send(
        http.Request('POST', _uri(baseUrl, path))
          ..headers.addAll(_jsonHeaders())
          ..body = jsonEncode(body),
      );
      return decoded is List<dynamic> ? decoded : const [];
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  Future<Map<String, dynamic>> putJson(
    String baseUrl,
    String path,
    Map<String, dynamic> body, {
    Duration? timeout,
  }) async {
    try {
      final decoded = await _send(
        http.Request('PUT', _uri(baseUrl, path))
          ..headers.addAll(_jsonHeaders())
          ..body = jsonEncode(body),
        timeout: timeout,
      );
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  Future<Map<String, dynamic>> patchJson(
    String baseUrl,
    String path,
  ) async {
    try {
      final decoded = await _send(
        http.Request('PATCH', _uri(baseUrl, path))
          ..headers.addAll(_jsonHeaders()),
      );
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  Future<void> delete(String baseUrl, String path) async {
    try {
      await _send(http.Request('DELETE', _uri(baseUrl, path))
        ..headers.addAll(_jsonHeaders()));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  /// Streams a binary body (PDF / attachment download).
  Future<http.Response> download(
    String baseUrl,
    String path,
  ) async {
    try {
      final response = await _client
          .get(
            _uri(baseUrl, path),
            headers: const {'Accept-Language': 'fa'},
          )
          .timeout(const Duration(seconds: 60));
      if (response.statusCode >= 400) {
        _throwFor(response);
      }
      return response;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  /// Multipart upload for attachments.
  Future<Map<String, dynamic>> uploadMultipart(
    String baseUrl,
    String path, {
    required String fieldName,
    required String fileName,
    required List<int> fileBytes,
    required Map<String, String> fields,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri(baseUrl, path));
      request.headers['Accept-Language'] = 'fa';
      request.files.add(
        http.MultipartFile.fromBytes(fieldName, fileBytes, filename: fileName),
      );
      request.fields.addAll(fields);
      final response = await _client.send(request).timeout(
            const Duration(seconds: 120),
          );
      final body = await http.Response.fromStream(response);
      if (body.statusCode >= 400) {
        _throwFor(body);
      }
      return jsonDecode(utf8.decode(body.bodyBytes)) as Map<String, dynamic>;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('connection.error', S.connectionError);
    }
  }

  void dispose() => _client.close();
}
