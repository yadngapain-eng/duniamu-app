import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class OfflineCacheService {
  static const String _prefixChapter = 'cache_chapter_';
  static const String _keyChapterList = 'cache_chapter_list';
  static const String _keyNovelCover = 'cache_novel_cover_';

  /// Simpan satu chapter ke cache lokal
  static Future<void> saveChapter({
    required String chapterId,
    required String novelId,
    required String title,
    required String content,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'id': chapterId,
      'novel_id': novelId,
      'title': title,
      'content': content,
      'saved_at': DateTime.now().millisecondsSinceEpoch,
    };
    await prefs.setString('$_prefixChapter$chapterId', jsonEncode(data));

    // Tambah ke daftar chapter yang di-cache
    final listRaw = prefs.getString(_keyChapterList);
    final list = listRaw != null ? (jsonDecode(listRaw) as List).cast<String>() : <String>[];
    if (!list.contains(chapterId)) {
      list.add(chapterId);
      await prefs.setString(_keyChapterList, jsonEncode(list));
    }
  }

  /// Ambil satu chapter dari cache lokal
  static Future<Map<String, dynamic>?> getChapter(String chapterId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefixChapter$chapterId');
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Cek apakah chapter sudah di-download
  static Future<bool> isChapterCached(String chapterId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('$_prefixChapter$chapterId');
  }

  /// Ambil daftar semua chapter yang di-cache
  static Future<List<String>> getCachedChapterIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyChapterList);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).cast<String>();
    } catch (_) {
      return [];
    }
  }

  /// Hapus satu chapter dari cache
  static Future<void> removeChapter(String chapterId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefixChapter$chapterId');
    final listRaw = prefs.getString(_keyChapterList);
    if (listRaw != null) {
      final list = (jsonDecode(listRaw) as List).cast<String>();
      list.remove(chapterId);
      await prefs.setString(_keyChapterList, jsonEncode(list));
    }
  }

  /// Hapus semua cache (untuk tombol "Clear Cache" di Settings)
  static Future<void> clearAllCache() async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getCachedChapterIds();
    for (final id in list) {
      await prefs.remove('$_prefixChapter$id');
    }
    await prefs.remove(_keyChapterList);
  }

  /// Hitung total ukuran cache (KB)
  static Future<int> getCacheSizeKB() async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getCachedChapterIds();
    int totalBytes = 0;
    for (final id in list) {
      final raw = prefs.getString('$_prefixChapter$id');
      if (raw != null) totalBytes += raw.length;
    }
    return (totalBytes / 1024).round();
  }

  /// Ambil info cache (jumlah + ukuran)
  static Future<Map<String, dynamic>> getCacheInfo() async {
    final list = await getCachedChapterIds();
    final sizeKB = await getCacheSizeKB();
    return {
      'count': list.length,
      'size_kb': sizeKB,
    };
  }
}
