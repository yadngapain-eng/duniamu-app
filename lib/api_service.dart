import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'debug_logger.dart';

class ApiService {
  static const List<String> _endpoints = [
    'https://duniamu.my.id/api',
    'https://duniamu-api.yadngapain.workers.dev/api',
  ];

  // FIX: Jangan pakai ConnectionTask, cukup pakai HttpClient biasa
  static http.Client _createClient() {
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 3);
    return IOClient(httpClient);
  }

  static Future<String?> getUserId() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('user_id');
  }

  static Future<void> saveUserId(String id) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('user_id', id);
  }

  static Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    await p.clear();
  }

  static Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body}) async {
    final logger = DebugLogger();
    final userId = await getUserId();
    final errors = <String>[];

    for (int i = 0; i < _endpoints.length; i++) {
      final endpoint = _endpoints[i];
      final fullUrl = '$endpoint$path';
      final startTime = DateTime.now();
      http.Client? client;

      try {
        client = _createClient();
        final uri = Uri.parse(fullUrl);
        final headers = <String, String>{
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        };

        logger.request('$method $fullUrl');
        if (body != null) logger.request('Body: ${jsonEncode(body)}');
        if (userId != null) logger.request('UserID: $userId');

        http.Response res;
        if (method == 'GET') {
          res = await client.get(uri, headers: headers).timeout(const Duration(seconds: 15));
        } else {
          res = await client.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 15));
        }

        final elapsed = DateTime.now().difference(startTime).inMilliseconds;
        logger.response('HTTP ${res.statusCode} (${elapsed}ms)');
        logger.response('Body: ${res.body.length > 300 ? res.body.substring(0, 300) + "..." : res.body}');

        if (res.statusCode >= 200 && res.statusCode < 300) {
          logger.success('$method $path OK');
          return jsonDecode(res.body);
        } else if (res.statusCode == 401 || res.statusCode == 400 || res.statusCode == 404) {
          logger.info('$method $path → HTTP ${res.statusCode} (expected)');
          return jsonDecode(res.body);
        }

        errors.add('$endpoint: HTTP ${res.statusCode}');
      } catch (e) {
        final elapsed = DateTime.now().difference(startTime).inMilliseconds;
        logger.error('$method $path FAILED (${elapsed}ms): $e');
        errors.add('$endpoint: $e');
      } finally {
        client?.close();
      }

      if (i < _endpoints.length - 1) {
        logger.info('Fallback ke endpoint ${i + 2}...');
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }

    logger.error('SEMUA ENDPOINT GAGAL: ${errors.join(" | ")}');
    return {
      'error': 'Koneksi gagal: ${errors.join(" | ")}',
      'tried_endpoints': errors,
    };
  }

  static Future<Map<String, dynamic>> get(String path) async {
    return _request('GET', path);
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    return _request('POST', path, body: body);
  }
}
