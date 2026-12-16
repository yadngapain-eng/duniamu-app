import 'package:flutter/material.dart';
import 'dart:developer' as developer;

class LogEntry {
  final DateTime timestamp;
  final String category;
  final String level;
  final String message;
  final String? stackTrace;

  LogEntry({
    required this.timestamp,
    required this.category,
    required this.level,
    required this.message,
    this.stackTrace,
  });

  String get icon {
    switch (level) {
      case 'SUCCESS': return '✅';
      case 'ERROR': return '❌';
      case 'WARN': return '⚠️';
      case 'REQ': return '⬆️';
      case 'RES': return '⬇️';
      default: return 'ℹ️';
    }
  }

  Color get color {
    switch (level) {
      case 'ERROR': return Colors.redAccent;
      case 'SUCCESS': return Colors.greenAccent;
      case 'REQ': return Colors.cyanAccent;
      case 'RES': return Colors.amberAccent;
      case 'WARN': return Colors.orangeAccent;
      default: return Colors.white70;
    }
  }

  String toText() {
    final t = timestamp.toString().substring(11, 23);
    final cat = '[$category]'.padRight(7);
    final base = '[$t] $cat $icon $message';
    if (stackTrace != null && stackTrace!.isNotEmpty) {
      final lines = stackTrace!.split('\n').take(3).join(' | ');
      return '$base\n   STACK: $lines';
    }
    return base;
  }
}

class DebugLogger {
  static final DebugLogger _instance = DebugLogger._internal();
  factory DebugLogger() => _instance;
  DebugLogger._internal();

  final List<LogEntry> _logs = [];
  final ValueNotifier<int> notifier = ValueNotifier<int>(0);
  int _unreadErrors = 0;
  final ValueNotifier<int> unreadNotifier = ValueNotifier<int>(0);

  void log(String category, String message, {String level = 'INFO', String? stackTrace}) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      category: category,
      level: level,
      message: message,
      stackTrace: stackTrace,
    );
    _logs.add(entry);
    if (_logs.length > 1000) _logs.removeAt(0);
    if (level == 'ERROR') {
      _unreadErrors++;
      unreadNotifier.value = _unreadErrors;
    }
    notifier.value++;
    developer.log(entry.toText(), name: 'Duniamu');
  }

  // Backward-compatible helpers (default category)
  void info(String msg, {String cat = 'SYS'}) => log(cat, msg, level: 'INFO');
  void success(String msg, {String cat = 'SYS'}) => log(cat, msg, level: 'SUCCESS');
  void error(String msg, {String cat = 'ERR', String? stack}) =>
      log(cat, msg, level: 'ERROR', stackTrace: stack);
  void warn(String msg, {String cat = 'SYS'}) => log(cat, msg, level: 'WARN');
  void request(String msg, {String cat = 'API'}) => log(cat, msg, level: 'REQ');
  void response(String msg, {String cat = 'API'}) => log(cat, msg, level: 'RES');

  void captureException(Object e, StackTrace st, {String cat = 'ERR'}) {
    log(cat, e.toString(), level: 'ERROR', stackTrace: st.toString());
  }

  void markRead() {
    _unreadErrors = 0;
    unreadNotifier.value = 0;
  }

  List<LogEntry> getLogs({String? category, String? level}) {
    return _logs.where((l) {
      if (category != null && category != 'ALL' && l.category != category) return false;
      if (level != null && l.level != level) return false;
      return true;
    }).toList();
  }

  List<String> getLogsText({String? category}) =>
      getLogs(category: category).map((l) => l.toText()).toList();

  String getAll({String? category}) =>
      getLogsText(category: category).join('\n');

  String getExport() {
    final buf = StringBuffer();
    buf.writeln('=== DUNIAMU DEBUG LOG ===');
    buf.writeln('Export time : ${DateTime.now()}');
    buf.writeln('Total entry : ${_logs.length}');
    final cats = _logs.map((l) => l.category).toSet().join(', ');
    buf.writeln('Categories  : $cats');
    buf.writeln('=' * 60);
    buf.writeln();
    for (final l in _logs) {
      buf.writeln(l.toText());
    }
    return buf.toString();
  }

  void clear() {
    _logs.clear();
    _unreadErrors = 0;
    unreadNotifier.value = 0;
    notifier.value++;
  }
}
