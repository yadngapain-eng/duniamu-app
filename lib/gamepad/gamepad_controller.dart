import 'dart:async';
import 'package:flutter/services.dart' show rootBundle;
import 'package:universal_gamepad/universal_gamepad.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Controller terpusat untuk gamepad.
/// Bungkus WebView dengan controller ini di setiap GamePlayerScreen.
class GamepadController {
  final WebViewController controller;
  StreamSubscription? _sub;
  bool _isInitialized = false;

  GamepadController(this.controller);

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;
    // Injeksi JS bridge
    final js = await rootBundle.loadString('assets/gamepad_bridge.js');
    await controller.runJavaScript(js);
    // Dengarkan event gamepad
    _sub = Gamepad.instance.events.listen((event) {
      if (event is GamepadButtonEvent) {
        final key = _mapButton(event.button);
        if (key.isEmpty) return;
        final action = event.pressed ? 'press' : 'release';
        controller.runJavaScript(
            "window.__duniamuGamepad && window.__duniamuGamepad.$action('$key');");
      }
    });
  }

  String _mapButton(GamepadButton b) {
    switch (b) {
      case GamepadButton.a: return 'Space';
      case GamepadButton.b: return 'Escape';
      case GamepadButton.x: return 'KeyX';
      case GamepadButton.y: return 'KeyY';
      case GamepadButton.dpadUp: return 'ArrowUp';
      case GamepadButton.dpadDown: return 'ArrowDown';
      case GamepadButton.dpadLeft: return 'ArrowLeft';
      case GamepadButton.dpadRight: return 'ArrowRight';
      default: return '';
    }
  }

  void dispose() => _sub?.cancel();
}
