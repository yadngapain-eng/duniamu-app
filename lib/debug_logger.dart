import 'package:flutter/material.dart';
import 'dart:developer' as developer;

class DebugLogger {
  static final DebugLogger _instance = DebugLogger._internal();
  factory DebugLogger() => _instance;
  DebugLogger._internal();

  final List<String> _logs = [];
  final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  void log(String type, String message) {
    final time = DateTime.now().toString().substring(11, 19);
    String icon = '📝';
    if (type == 'INFO') icon = 'ℹ️';
    if (type == 'SUCCESS') icon = '✅';
    if (type == 'ERROR') icon = '❌';
    if (type == 'REQ') icon = '⬆️';
    if (type == 'RES') icon = '⬇️';
    if (type == 'WARN') icon = '⚠️';

    final logLine = '[$time] $icon $message';
    _logs.add(logLine);
    
    // Batasi maksimal 300 baris
    if (_logs.length > 300) _logs.removeAt(0);
    
    notifier.value++;
    developer.log(logLine, name: 'Duniamu');
  }

  void info(String msg) => log('INFO', msg);
  void success(String msg) => log('SUCCESS', msg);
  void error(String msg) => log('ERROR', msg);
  void warn(String msg) => log('WARN', msg);
  void request(String msg) => log('REQ', msg);
  void response(String msg) => log('RES', msg);

  List<String> getLogs() => List.unmodifiable(_logs);
  String getAll() => _logs.join('\n');
  void clear() { _logs.clear(); notifier.value++; }
}
