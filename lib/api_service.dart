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
    try {
      final res = await http.get(Uri.parse('$baseUrl/app_init'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['ok'] == true) {
          appConfig = data['settings'] ?? {};
          endpoints = data['endpoints'] ?? {};
          business = data['business'] ?? {};
        }
      }
    } catch (e) {
      print("Gagal memuat konfigurasi: $e");
    }
  }

  static String getEndpoint(String key) => endpoints[key] ?? '/$key';
  static String getBusiness(String key, {String fallback = ''}) => business[key] ?? fallback;
  static int getBusinessInt(String key, {int fallback = 0}) => int.tryParse(business[key]?.toString() ?? '') ?? fallback;
  static double getBusinessDouble(String key, {double fallback = 0.0}) => double.tryParse(business[key]?.toString() ?? '') ?? fallback;
  static bool getBusinessBool(String key, {bool fallback = false}) => (business[key]?.toString().toLowerCase() ?? '') == 'true' || fallback;

  static Future<Map<String, dynamic>> get(String path) async {
    final userId = await getUserId();
    try {
      final res = await http.get(
        Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        },
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body);
      } else {
        try {
          final errData = jsonDecode(res.body);
          return {'error': errData['error']?.toString() ?? 'Terjadi kesalahan.'};
        } catch (_) {
          return {'error': 'Gagal memuat data (HTTP ${res.statusCode}).'};
        }
      }
    } catch (e) {
      return {'error': 'Gagal terhubung: $e'};
    }
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final userId = await getUserId();
    try {
      final res = await http.post(
        Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          if (userId != null) 'X-User-Id': userId,
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body);
      } else {
        try {
          final errData = jsonDecode(res.body);
          return {'error': errData['error']?.toString() ?? 'Terjadi kesalahan.'};
        } catch (_) {
          return {'error': 'Gagal mengirim data (HTTP ${res.statusCode}).'};
        }
      }
    } catch (e) {
      return {'error': 'Gagal terhubung: $e'};
    }
  }
}
