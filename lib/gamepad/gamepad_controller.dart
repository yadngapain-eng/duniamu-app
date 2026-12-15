import 'package:webview_flutter/webview_flutter.dart';
import 'gamepad_bridge.dart';

/// Wrapper kompatibilitas. Tanpa dependency native.
class GamepadController {
  final WebViewController controller;
  GamepadController(this.controller);

  Future<void> init() async {
    await GamepadBridge.inject(controller);
  }

  void dispose() {}
}
