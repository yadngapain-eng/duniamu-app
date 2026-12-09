import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Multi-endpoint fallback
  static const List<String> _endpoints = [
    'https://duniamu.my.id/api',
    'https://duniamu-api.yadngapain.workers.dev/api',
    'https://104.21.23.179/api',
  ];

  static const String _domainHeader = 'duniamu.my.id';

  static http.Client _createClient() {
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 3)
      ..badCertificateCallback = (cert, host, port) => true;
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
    final userId = await getUserId();
    String lastError = 'Semua endpoint gagal';
    final errors = <String>[];

    for (int i = 0; i < _endpoints.length; i++) {
      final endpoint = _endpoints[i];
      http.Client? client;

      try {
        client = _createClient();
        final uri = Uri.parse('$endpoint$path');

        final headers = <String, String>{
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        };

        // Kalau URL pakai IP, override Host header
        if (RegExp(r'^https?://\d+\.\d+\.\d+\.\d+').hasMatch(endpoint)) {
          headers['Host'] = _domainHeader;
        }

        http.Response res;
        if (method == 'GET') {
          res = await client.get(uri, headers: headers).timeout(const Duration(seconds: 15));
        } else {
          res = await client.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 15));
        }

        if (res.statusCode >= 200 && res.statusCode < 300) {
          await _saveWorkingEndpoint(endpoint);
          return jsonDecode(res.body);
        } else if (res.statusCode == 401 || res.statusCode == 400 || res.statusCode == 404) {
          return jsonDecode(res.body);
        }

        errors.add('$endpoint: HTTP ${res.statusCode}');
        lastError = 'HTTP ${res.statusCode} dari $endpoint';
      } catch (e) {
        errors.add('$endpoint: $e');
        lastError = e.toString();
      } finally {
        client?.close();
      }

      if (i < _endpoints.length - 1) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }

    return {
      'error': 'Koneksi gagal: $lastError',
      'tried_endpoints': errors,
    };
  }

  static Future<void> _saveWorkingEndpoint(String endpoint) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('working_endpoint', endpoint);
  }

  static Future<String?> getWorkingEndpoint() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('working_endpoint');
  }

  static Future<Map<String, dynamic>> get(String path) async {
    return _request('GET', path);
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    return _request('POST', path, body: body);
  }
}
