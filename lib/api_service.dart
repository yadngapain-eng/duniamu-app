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

  // --- PESAN ERROR HOROR ---
  static String _getHorrorError(String? technicalError) {
    if (technicalError == null) return 'Portal menuju Duniamu tertutup oleh kabut gaib.';
    
    final err = technicalError.toLowerCase();
    if (err.contains('socketexception') || err.contains('connection') || err.contains('timeout')) {
      return 'Sinyal terputus... Kabut gaib menghalangi pandanganmu. Pastikan kau terhubung ke internet, atau arsip terkutuk ini akan tetap terkunci.';
    }
    if (err.contains('401') || err.contains('unauthorized')) {
      return 'Identitasmu tidak dikenali oleh entitas penjaga gerbang. Silakan ritual login kembali.';
    }
    if (err.contains('404')) {
      return 'Arsip yang kau cari telah lenyap ditelan dimensi lain.';
    }
    if (err.contains('500') || err.contains('server')) {
      return 'Altar server sedang retak. Para entitas kegelapan sedang bergejolak. Coba lagi nanti.';
    }
    if (err.contains('saldo') || err.contains('coin')) {
      return 'Darahmu (koin) tidak cukup untuk membayar upeti kepada entitas.';
    }
    return 'Akses ditolak oleh entitas kegelapan. (Kode: ${technicalError.length > 30 ? technicalError.substring(0, 30) : technicalError}...)';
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

      if (res.statusCode >= 200 && res.statusCode < 300) {
        logger.success('GET $path OK');
        return jsonDecode(res.body);
      } else {
        logger.error('GET $path GAGAL: HTTP ${res.statusCode}');
        try {
          final errData = jsonDecode(res.body);
          // Gunakan pesan dari server jika ada, jika tidak gunakan pesan horor
          String errMsg = errData['error']?.toString() ?? '';
          // Sembunyikan error database mentah
          if (errMsg.contains('D1_ERROR') || errMsg.contains('SQLITE')) {
            return {'error': 'Altar database sedang retak. Entitas kegelapan gagal membaca arsip.'};
          }
          return {'error': errMsg.isNotEmpty ? errMsg : _getHorrorError('HTTP ${res.statusCode}')};
        } catch (_) {
          return {'error': _getHorrorError('HTTP ${res.statusCode}')};
        }
      }
    } catch (e) {
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      logger.error('GET $path FAILED (${elapsed}ms): $e');
      return {'error': _getHorrorError(e.toString())};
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

      if (res.statusCode >= 200 && res.statusCode < 300) {
        logger.success('POST $path OK');
        return jsonDecode(res.body);
      } else {
        logger.error('POST $path GAGAL: HTTP ${res.statusCode}');
        try {
          final errData = jsonDecode(res.body);
          String errMsg = errData['error']?.toString() ?? '';
          // Sembunyikan error database mentah
          if (errMsg.contains('D1_ERROR') || errMsg.contains('SQLITE')) {
            return {'error': 'Altar database sedang retak. Entitas kegelapan gagal membaca arsip.'};
          }
          return {'error': errMsg.isNotEmpty ? errMsg : _getHorrorError('HTTP ${res.statusCode}')};
        } catch (_) {
          return {'error': _getHorrorError('HTTP ${res.statusCode}')};
        }
      }
    } catch (e) {
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      logger.error('POST $path FAILED (${elapsed}ms): $e');
      return {'error': _getHorrorError(e.toString())};
    }
  }
}
