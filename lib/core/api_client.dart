import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

/// Thin HTTP wrapper with a short in-memory cache and friendly errors.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, _Entry> _cache = {};

  static const _headers = {
    // Some publishers block browser-like agents from non-browsers; a plain
    // client name is accepted by every source the app uses.
    'User-Agent': 'BNSports/1.0',
    'Accept': '*/*',
  };

  Future<String> getText(
    String url, {
    Duration ttl = const Duration(seconds: 45),
    bool force = false,
  }) async {
    final hit = _cache[url];
    if (!force && hit != null && DateTime.now().isBefore(hit.expires)) {
      return hit.body;
    }
    try {
      final res = await _client
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw ApiException('Server returned ${res.statusCode}');
      }
      final body = utf8.decode(res.bodyBytes, allowMalformed: true);
      _cache[url] = _Entry(body, DateTime.now().add(ttl));
      return body;
    } on SocketException {
      if (hit != null) return hit.body;
      throw const ApiException('No internet connection');
    } on TimeoutException {
      if (hit != null) return hit.body;
      throw const ApiException('The request timed out');
    } on http.ClientException {
      if (hit != null) return hit.body;
      throw const ApiException('Could not reach the server');
    }
  }

  Future<Map<String, dynamic>> getJson(
    String url, {
    Duration ttl = const Duration(seconds: 45),
    bool force = false,
  }) async {
    final text = await getText(url, ttl: ttl, force: force);
    final decoded = json.decode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiException('Unexpected response');
  }

  void invalidate(bool Function(String url) test) =>
      _cache.removeWhere((k, _) => test(k));
}

class _Entry {
  final String body;
  final DateTime expires;
  _Entry(this.body, this.expires);
}
