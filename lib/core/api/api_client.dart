import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_session.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Thin HTTP client for Django DRF (`success_response` envelope).
class ApiClient {
  ApiClient({http.Client? client, Future<String?> Function()? tokenProvider})
      : _client = client ?? http.Client(),
        tokenProvider = tokenProvider ?? _sessionToken;

  final http.Client _client;
  final Future<String?> Function()? tokenProvider;

  static const Duration timeout = Duration(seconds: 20);

  static Future<String?> _sessionToken() async => ApiSession.access;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$normalized').replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Accept-Language': ApiSession.language,
    };
    final token = await tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() async => _client.get(_uri(path, query), headers: await _headers()));

  Future<dynamic> post(String path, {Object? body}) => _send(
        () async => _client.post(
          _uri(path),
          headers: await _headers(),
          body: body == null ? null : jsonEncode(body),
        ),
      );

  Future<dynamic> patch(String path, {Object? body}) => _send(
        () async => _client.patch(
          _uri(path),
          headers: await _headers(),
          body: body == null ? null : jsonEncode(body),
        ),
      );

  Future<dynamic> delete(String path) =>
      _send(() async => _client.delete(_uri(path), headers: await _headers()));

  /// Sends a request; on 401 refreshes the access token once and retries.
  Future<dynamic> _send(Future<http.Response> Function() request) async {
    var res = await request().timeout(timeout);
    if (res.statusCode == 401 && await _refresh()) {
      res = await request().timeout(timeout);
    }
    return _decode(res);
  }

  static Future<bool>? _refreshing;

  Future<bool> _refresh() {
    final refresh = ApiSession.refresh;
    if (refresh == null || refresh.isEmpty) return Future.value(false);
    return _refreshing ??= () async {
      try {
        final res = await _client
            .post(
              _uri('/auth/token/refresh/'),
              headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
              body: jsonEncode({'refresh': refresh}),
            )
            .timeout(timeout);
        if (res.statusCode != 200) {
          await ApiSession.clear();
          return false;
        }
        final body = jsonDecode(res.body);
        final data = body is Map && body['data'] is Map ? body['data'] as Map : body as Map;
        await ApiSession.save(
          access: data['access']?.toString(),
          refresh: data['refresh']?.toString(),
        );
        return true;
      } catch (_) {
        return false;
      } finally {
        _refreshing = null;
      }
    }();
  }

  dynamic _decode(http.Response res) {
    dynamic body;
    try {
      body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (body is Map && body.containsKey('data')) return body['data'];
      return body;
    }
    String message = 'Request failed (${res.statusCode})';
    if (body is Map) {
      final errors = body['errors'];
      if (errors is String) {
        message = errors;
      } else if (errors is Map && errors['detail'] != null) {
        message = errors['detail'].toString();
      } else if (errors is Map && errors.isNotEmpty) {
        message = errors.values
            .map((v) => v is List ? v.join(' ') : v.toString())
            .join(' ');
      } else if (body['detail'] != null) {
        message = body['detail'].toString();
      } else if (body['message'] != null) {
        message = body['message'].toString();
      } else {
        final parts = <String>[];
        for (final value in body.values) {
          if (value is List && value.isNotEmpty) {
            parts.add(value.join(' '));
          }
        }
        if (parts.isNotEmpty) message = parts.join(' ');
      }
    }
    throw ApiException(message, statusCode: res.statusCode);
  }

  void close() => _client.close();
}

/// DRF sends DecimalFields as strings ("250.00"): parse numbers either way.
double? asDouble(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

int? asInt(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v') ?? double.tryParse('$v')?.toInt());
