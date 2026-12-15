import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

/// Injeksi gamepad (W3C Gamepad API + overlay sentuh) ke WebView.
/// Tanpa plugin native — hanya asset JS.
class GamepadBridge {
  final WebViewController controller;
  bool _started = false;
  GamepadBridge(this.controller);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await inject(controller);
  }

  static Future<void> inject(WebViewController c) async {
    try {
      final js = await rootBundle.loadString('assets/gamepad_bridge.js');
      await c.runJavaScript(js);
    } catch (_) {}
  }

  void dispose() { _started = false; }
}
