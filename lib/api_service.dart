import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'debug_logger.dart';

class ApiService {
  static const String baseUrl = 'https://duniamu.my.id/api';

  static Map<String, dynamic> appConfig = {};
  static Map<String, dynamic> endpoints = {};
  static Map<String, dynamic> business = {};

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

  static Future<void> loadAppConfig() async {
    final logger = DebugLogger();
    final sw = Stopwatch()..start();
    try {
      final res = await http.get(Uri.parse('$baseUrl/app_init'))
          .timeout(const Duration(seconds: 15));
      logger.info(
        LogCategory.api,
        'GET /app_init → ${res.statusCode}',
        msg: '${sw.elapsedMilliseconds}ms, ${res.body.length}B',
        ctx: {'status': res.statusCode, 'ms': sw.elapsedMilliseconds,
              'bytes': res.body.length},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['ok'] == true) {
          appConfig = data['settings'] ?? {};
          endpoints = data['endpoints'] ?? {};
          business = data['business'] ?? {};
          logger.info(
            LogCategory.api,
            'App config loaded',
            msg: '${appConfig.length} settings, ${endpoints.length} endpoints, '
                 '${business.length} business',
            ctx: {'settings': appConfig.length,
                  'endpoints': endpoints.length,
                  'business': business.length},
          );
        }
      }
    } catch (e, st) {
      logger.logError(LogCategory.api, 'GET /app_init FAILED',
          msg: e.toString(), stack: st.toString());
    }
  }

  static String getEndpoint(String key) => endpoints[key] ?? '/$key';
  static String getBusiness(String key, {String fallback = ''}) =>
      business[key] ?? fallback;
  static int getBusinessInt(String key, {int fallback = 0}) =>
      int.tryParse(business[key]?.toString() ?? '') ?? fallback;
  static double getBusinessDouble(String key, {double fallback = 0.0}) =>
      double.tryParse(business[key]?.toString() ?? '') ?? fallback;
  static bool getBusinessBool(String key, {bool fallback = false}) =>
      (business[key]?.toString().toLowerCase() ?? '') == 'true' || fallback;

  static Future<Map<String, dynamic>> get(String path) async {
    final logger = DebugLogger();
    final userId = await getUserId();
    final fullUrl = '$baseUrl$path';
    final sw = Stopwatch()..start();

    logger.logDebug(LogCategory.api, 'GET $path',
        ctx: {'url': fullUrl, 'auth': userId != null});

    try {
      final res = await http.get(
        Uri.parse(fullUrl),
        headers: {
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        },
      ).timeout(const Duration(seconds: 15));

      logger.info(
        LogCategory.api,
        'GET $path → ${res.statusCode}',
        msg: '${sw.elapsedMilliseconds}ms, ${res.body.length}B',
        ctx: {'status': res.statusCode, 'ms': sw.elapsedMilliseconds,
              'bytes': res.body.length},
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body);
      } else {
        logger.logWarn(LogCategory.api, 'GET $path non-2xx',
            msg: 'Status ${res.statusCode}',
            ctx: {'body_preview': res.body.substring(0,
                res.body.length > 200 ? 200 : res.body.length)});
        try {
          final errData = jsonDecode(res.body);
          return {'error': errData['error']?.toString() ?? 'Terjadi kesalahan.'};
        } catch (_) {
          return {'error': 'Gagal memuat data (HTTP ${res.statusCode}).'};
        }
      }
    } catch (e, st) {
      logger.logError(LogCategory.api, 'GET $path FAILED',
          msg: e.toString(), stack: st.toString(),
          ctx: {'url': fullUrl, 'ms': sw.elapsedMilliseconds});
      return {'error': 'Gagal terhubung: $e'};
    }
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final logger = DebugLogger();
    final userId = await getUserId();
    final fullUrl = '$baseUrl$path';
    final sw = Stopwatch()..start();

    logger.logDebug(LogCategory.api, 'POST $path',
        ctx: {'url': fullUrl, 'auth': userId != null,
              'body_keys': body.keys.toList()});

    try {
      final res = await http.post(
        Uri.parse(fullUrl),
        headers: {
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      logger.info(
        LogCategory.api,
        'POST $path → ${res.statusCode}',
        msg: '${sw.elapsedMilliseconds}ms, ${res.body.length}B',
        ctx: {'status': res.statusCode, 'ms': sw.elapsedMilliseconds,
              'bytes': res.body.length},
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body);
      } else {
        logger.logWarn(LogCategory.api, 'POST $path non-2xx',
            msg: 'Status ${res.statusCode}');
        try {
          final errData = jsonDecode(res.body);
          return {'error': errData['error']?.toString() ?? 'Terjadi kesalahan.'};
        } catch (_) {
          return {'error': 'Gagal mengirim data (HTTP ${res.statusCode}).'};
        }
      }
    } catch (e, st) {
      logger.logError(LogCategory.api, 'POST $path FAILED',
          msg: e.toString(), stack: st.toString(),
          ctx: {'url': fullUrl, 'ms': sw.elapsedMilliseconds});
      return {'error': 'Gagal terhubung: $e'};
    }
  }
}
