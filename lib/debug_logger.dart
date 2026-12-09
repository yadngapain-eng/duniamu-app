import 'package:flutter/material.dart';

class DebugLogger {
  static final DebugLogger _instance = DebugLogger._internal();
  factory DebugLogger() => _instance;
  DebugLogger._internal();

  final List<String> _logs = [];
  final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  void log(String type, String message) {
    final time = DateTime.now().toString().substring(11, 19);
    final icon = _getIcon(type);
    _logs.add('[$time] $icon $message');
    if (_logs.length > 300) _logs.removeAt(0); // Batasi 300 baris
    notifier.value++;
    debugPrint('[$type] $message');
  }

  void info(String msg) => log('INFO', msg);
  void error(String msg) => log('ERROR', msg);
  void success(String msg) => log('SUCCESS', msg);
  void request(String msg) => log('REQ', msg);
  void response(String msg) => log('RES', msg);

  String _getIcon(String type) {
    switch (type) {
      case 'INFO': return 'ℹ️';
      case 'ERROR': return '❌';
      case 'SUCCESS': return '✅';
      case 'REQ': return '⬆️';
      case 'RES': return '⬇️';
      default: return '📝';
    }
  }

  List<String> getLogs() => List.unmodifiable(_logs);
  String getAll() => _logs.join('\n');
  void clear() { _logs.clear(); notifier.value++; }
}
