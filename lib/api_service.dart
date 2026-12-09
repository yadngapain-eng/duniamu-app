import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'debug_logger.dart';

class ApiService {
  static const List<String> _endpoints = [
    'https://duniamu.my.id/api',
    'https://duniamu-api.yadngapain.workers.dev/api',
  ];

  // Cache HttpClient agar pakai DNS system Android
  static HttpClient? _cachedHttpClient;

  static http.Client _createClient() {
    // Buat HttpClient baru SETIAP request untuk paksa fresh DNS
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 3)
      // Pakai system DNS resolver (default)
      ..autoUncompress = true;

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

  // ============================================================
  // STRATEGI: Manual DNS Resolution + HTTP request ke IP
  // ============================================================
  static Future<String?> _resolveDnsManually(String hostname) async {
    final logger = DebugLogger();
    try {
      // Pakai InternetAddress.lookup yang pakai DNS system Android
      final addresses = await InternetAddress.lookup(hostname)
          .timeout(const Duration(seconds: 10));
      
      if (addresses.isNotEmpty) {
        logger.info('DNS resolve $hostname → ${addresses.first.address}');
        return addresses.first.address;
      }
      logger.error('DNS resolve $hostname: 0 alamat');
      return null;
    } catch (e) {
      logger.error('DNS resolve $hostname gagal: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body}) async {
    final logger = DebugLogger();
    final userId = await getUserId();
    final errors = <String>[];

    for (int i = 0; i < _endpoints.length; i++) {
      final endpoint = _endpoints[i];
      final startTime = DateTime.now();
      final host = Uri.parse(endpoint).host;
      
      try {
        // STEP 1: Resolve DNS manual pakai system resolver
        logger.request('$method $endpoint$path');
        logger.info('Resolving DNS untuk $host...');
        
        final ip = await _resolveDnsManually(host);
        if (ip == null) {
          throw Exception('DNS resolve gagal untuk $host');
        }

        // STEP 2: Connect langsung ke IP dengan SNI/host header
        logger.info('Connecting ke IP $ip (Host: $host)');
        
        // Buat HttpClient dengan custom connection factory
        final httpClient = HttpClient()
          ..connectionTimeout = const Duration(seconds: 15)
          ..idleTimeout = const Duration(seconds: 3)
          ..badCertificateCallback = (cert, h, port) {
            logger.info('Cert callback: $h');
            return true;
          };

        // Override connection untuk pakai IP manual
        httpClient.connectionFactory = (Uri uri, String? proxyHost, int? proxyPort) async {
          logger.info('Connecting socket: ${uri.host}:${uri.port}');
          final socket = await Socket.connect(
            ip,
            uri.port,
            timeout: const Duration(seconds: 15),
          );
          logger.success('Socket connected ke $ip');
          return ConnectionTask.fromSocket(Future.value(socket), () {});
        };

        final client = IOClient(httpClient);
        
        try {
          final uri = Uri.parse('$endpoint$path');
          final headers = <String, String>{
            'Content-Type': 'application/json',
            'Host': host, // Penting: set Host header untuk SNI
            if (userId != null) 'X-User-Id': userId,
          };

          http.Response res;
          if (method == 'GET') {
            res = await client.get(uri, headers: headers)
                .timeout(const Duration(seconds: 15));
          } else {
            res = await client.post(uri, headers: headers, body: jsonEncode(body ?? {}))
                .timeout(const Duration(seconds: 15));
          }

          final elapsed = DateTime.now().difference(startTime).inMilliseconds;
          logger.response('HTTP ${res.statusCode} (${elapsed}ms)');
          logger.response('Body: ${res.body.length > 200 ? res.body.substring(0, 200) + "..." : res.body}');

          if (res.statusCode >= 200 && res.statusCode < 300) {
            logger.success('$method $path OK via $endpoint');
            return jsonDecode(res.body);
          } else if (res.statusCode == 401 || res.statusCode == 400 || res.statusCode == 404) {
            logger.info('$method $path → HTTP ${res.statusCode}');
            return jsonDecode(res.body);
          }

          errors.add('$endpoint: HTTP ${res.statusCode}');
        } finally {
          client.close();
        }
      } catch (e) {
        final elapsed = DateTime.now().difference(startTime).inMilliseconds;
        logger.error('$method $path FAILED (${elapsed}ms): $e');
        errors.add('$endpoint: $e');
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
