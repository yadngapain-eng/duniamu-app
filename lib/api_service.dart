import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'debug_logger.dart';

class ApiService {
  static const String baseUrl = 'https://duniamu.my.id/api';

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

  static Future<Map<String, dynamic>> get(String path) async {
    final logger = DebugLogger();
    final userId = await getUserId();
    final fullUrl = '$baseUrl$path';
    final startTime = DateTime.now();

    try {
      logger.request('GET $fullUrl');
      if (userId != null) logger.info('UserID: $userId');

      final res = await http.get(
        Uri.parse(fullUrl),
        headers: {
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        },
      ).timeout(const Duration(seconds: 15));

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      logger.response('HTTP ${res.statusCode} (${elapsed}ms)');
      
      final bodyPreview = res.body.length > 300 ? res.body.substring(0, 300) + '...' : res.body;
      logger.response('Body: $bodyPreview');

      if (res.statusCode >= 200 && res.statusCode < 300) {
        logger.success('GET $path OK');
        return jsonDecode(res.body);
      } else {
        logger.error('GET $path GAGAL: HTTP ${res.statusCode}');
        try {
          final errData = jsonDecode(res.body);
          return {'error': errData['error']?.toString() ?? 'Terjadi kesalahan mistis'};
        } catch (_) {
          return {'error': 'Akses ditolak oleh entitas kegelapan (HTTP ${res.statusCode})'};
        }
      }
    } catch (e) {
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      logger.error('GET $path FAILED (${elapsed}ms): $e');
      return {'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final logger = DebugLogger();
    final userId = await getUserId();
    final fullUrl = '$baseUrl$path';
    final startTime = DateTime.now();

    try {
      logger.request('POST $fullUrl');
      logger.request('Body: ${jsonEncode(body)}');
      if (userId != null) logger.info('UserID: $userId');

      final res = await http.post(
        Uri.parse(fullUrl),
        headers: {
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      logger.response('HTTP ${res.statusCode} (${elapsed}ms)');
      
      final bodyPreview = res.body.length > 300 ? res.body.substring(0, 300) + '...' : res.body;
      logger.response('Body: $bodyPreview');

      if (res.statusCode >= 200 && res.statusCode < 300) {
        logger.success('POST $path OK');
        return jsonDecode(res.body);
      } else {
        logger.error('POST $path GAGAL: HTTP ${res.statusCode}');
        try {
          final errData = jsonDecode(res.body);
          return {'error': errData['error']?.toString() ?? 'Terjadi kesalahan mistis'};
        } catch (_) {
          return {'error': 'Akses ditolak oleh entitas kegelapan (HTTP ${res.statusCode})'};
        }
      }
    } catch (e) {
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      logger.error('POST $path FAILED (${elapsed}ms): $e');
      return {'error': e.toString()};
    }
  }
}
