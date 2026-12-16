import 'dart:convert';
import 'package:flutter/material.dart';
import 'dart:developer' as developer;

enum LogSeverity { debug, info, warn, error, critical }
enum LogCategory { api, game, webview, ui, nav, auth, perf, watchdog, system, user }

class LogEntry {
  final String id;
  final DateTime timestamp;
  final Duration? duration;
  final LogSeverity severity;
  final LogCategory category;
  final String title;
  final String message;
  final String? stackTrace;
  final Map<String, dynamic>? context;

  LogEntry({
    String? id,
    DateTime? timestamp,
    this.duration,
    this.severity = LogSeverity.info,
    required this.category,
    required this.title,
    required this.message,
    this.stackTrace,
    this.context,
  }) : id = id ?? '${DateTime.now().microsecondsSinceEpoch}',
       timestamp = timestamp ?? DateTime.now();

  String get icon {
    switch (severity) {
      case LogSeverity.critical: return '🔥';
      case LogSeverity.error: return '❌';
      case LogSeverity.warn: return '⚠️';
      case LogSeverity.info: return 'ℹ️';
      case LogSeverity.debug: return '🔎';
    }
  }

  String get categoryTag => category.name.toUpperCase();

  Color get color {
    switch (severity) {
      case LogSeverity.critical: return const Color(0xFFFF1744);
      case LogSeverity.error: return Colors.redAccent;
      case LogSeverity.warn: return Colors.orangeAccent;
      case LogSeverity.info: return Colors.white70;
      case LogSeverity.debug: return Colors.white38;
    }
  }

  String toText() {
    final t = timestamp.toString().substring(11, 23);
    final dur = duration != null ? ' (${duration!.inMilliseconds}ms)' : '';
    final buf = StringBuffer();
    buf.write('[$t] [$categoryTag] $icon $title$dur');
    if (message.isNotEmpty && message != title) {
      buf.write('\n   $message');
    }
    if (context != null && context!.isNotEmpty) {
      buf.write('\n   CTX: ${jsonEncode(context)}');
    }
    if (stackTrace != null && stackTrace!.isNotEmpty) {
      final lines = stackTrace!.split('\n').take(5).join(' | ');
      buf.write('\n   STACK: $lines');
    }
    return buf.toString();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ts': timestamp.toIso8601String(),
    'sev': severity.name,
    'cat': category.name,
    'title': title,
    'msg': message,
    if (duration != null) 'dur_ms': duration!.inMilliseconds,
    if (stackTrace != null) 'stack': stackTrace,
    if (context != null) 'ctx': context,
  };

  String toShort() {
    final t = timestamp.toString().substring(11, 19);
    return '[$t] [$categoryTag] $icon $title';
  }
}

class DebugLogger {
  static final DebugLogger _instance = DebugLogger._internal();
  factory DebugLogger() => _instance;
  DebugLogger._internal();

  final List<LogEntry> _logs = [];
  final ValueNotifier<int> notifier = ValueNotifier<int>(0);
  int _unreadCritical = 0;
  int _unreadError = 0;
  final ValueNotifier<int> unreadNotifier = ValueNotifier<int>(0);
  final Map<String, DateTime> _timers = {};

  void add(LogEntry entry) {
    _logs.add(entry);
    if (_logs.length > 5000) _logs.removeAt(0);
    if (entry.severity == LogSeverity.critical) _unreadCritical++;
    else if (entry.severity == LogSeverity.error) _unreadError++;
    if (entry.severity.index >= LogSeverity.error.index) {
      unreadNotifier.value = _unreadCritical + _unreadError;
    }
    notifier.value++;
    developer.log(entry.toText(), name: 'Duniamu');
  }

  void debug(LogCategory c, String title,
          {String msg = '', Map<String, dynamic>? ctx}) =>
      add(LogEntry(category: c, title: title, message: msg,
                   context: ctx, severity: LogSeverity.debug));

  void info(LogCategory c, String title,
          {String msg = '', Map<String, dynamic>? ctx, String? stack}) =>
      add(LogEntry(category: c, title: title, message: msg,
                   context: ctx, stackTrace: stack, severity: LogSeverity.info));

  void warn(LogCategory c, String title,
          {String msg = '', Map<String, dynamic>? ctx, String? stack}) =>
      add(LogEntry(category: c, title: title, message: msg,
                   context: ctx, stackTrace: stack, severity: LogSeverity.warn));

  void error(LogCategory c, String title,
          {String msg = '', Map<String, dynamic>? ctx, String? stack}) =>
      add(LogEntry(category: c, title: title, message: msg,
                   context: ctx, stackTrace: stack, severity: LogSeverity.error));

  void critical(LogCategory c, String title,
          {String msg = '', Map<String, dynamic>? ctx, String? stack}) =>
      add(LogEntry(category: c, title: title, message: msg,
                   context: ctx, stackTrace: stack, severity: LogSeverity.critical));

  void startTimer(String name) { _timers[name] = DateTime.now(); }

  Duration endTimer(String name, LogCategory c, String title,
      {String msg = '', Map<String, dynamic>? ctx}) {
    final start = _timers.remove(name);
    final dur = start != null ? DateTime.now().difference(start) : Duration.zero;
    add(LogEntry(category: c, title: title, message: msg, duration: dur,
                 context: ctx, severity: LogSeverity.info));
    return dur;
  }

  // Backward compat
  void success(String msg, {String cat = 'SYS'}) => info(_c(cat), msg);
  void request(String msg, {String cat = 'API'}) => debug(_c(cat), msg);
  void response(String msg, {String cat = 'API'}) => debug(_c(cat), msg);

  LogCategory _c(String s) {
    s = s.toLowerCase();
    for (final x in LogCategory.values) { if (x.name == s) return x; }
    return LogCategory.system;
  }

  List<LogEntry> getEntries({LogCategory? category, LogSeverity? minSeverity,
                              String? search}) {
    return _logs.where((l) {
      if (category != null && l.category != category) return false;
      if (minSeverity != null && l.severity.index < minSeverity.index) return false;
      if (search != null && search.isNotEmpty) {
        final s = search.toLowerCase();
        if (!l.title.toLowerCase().contains(s) &&
            !l.message.toLowerCase().contains(s)) return false;
      }
      return true;
    }).toList();
  }

  List<String> getLogsText({LogCategory? category}) =>
      getEntries(category: category).map((l) => l.toText()).toList();

  String getAll({LogCategory? category, LogSeverity? minSeverity}) =>
      getEntries(category: category, minSeverity: minSeverity)
          .map((l) => l.toText()).join('\n');

  String getExport({bool json = false}) {
    if (json) return jsonEncode(_logs.map((l) => l.toJson()).toList());
    final buf = StringBuffer();
    buf.writeln('=== DUNIAMU DEBUG LOG ===');
    buf.writeln('Export time : ${DateTime.now()}');
    buf.writeln('Total entry : ${_logs.length}');
    final counts = <String, int>{};
    for (final l in _logs) {
      final k = '${l.category.name}/${l.severity.name}';
      counts[k] = (counts[k] ?? 0) + 1;
    }
    buf.writeln('Counts      : ${jsonEncode(counts)}');
    buf.writeln('=' * 60);
    buf.writeln();
    for (final l in _logs) { buf.writeln(l.toText()); }
    return buf.toString();
  }

  List<LogEntry> getAllEntries() => List.unmodifiable(_logs);

  void markRead() {
    _unreadCritical = 0; _unreadError = 0;
    unreadNotifier.value = 0;
  }

  void clear() {
    _logs.clear(); _timers.clear();
    _unreadCritical = 0; _unreadError = 0;
    unreadNotifier.value = 0;
    notifier.value++;
  }
}
