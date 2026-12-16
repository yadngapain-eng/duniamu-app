import 'dart:async';
import 'debug_logger.dart';

class GameWatchdog {
  static final Map<String, Timer> _timers = {};
  static final Map<String, DateTime> _startTimes = {};
  static final Map<String, bool> _frameReceived = {};
  static final Map<String, DateTime> _lastFrame = {};

  static void start(String gameName,
      {Duration timeout = const Duration(seconds: 20)}) {
    cancel(gameName);
    _startTimes[gameName] = DateTime.now();
    _frameReceived[gameName] = false;
    _lastFrame[gameName] = DateTime.now();

    DebugLogger().startTimer('wd_$gameName');
    DebugLogger().logInfo(
      LogCategory.watchdog,
      'Watchdog START: $gameName',
      msg: 'Akan trigger CRITICAL jika tidak ada frame dalam ${timeout.inSeconds}s',
      ctx: {'game': gameName, 'timeout_s': timeout.inSeconds},
    );

    _timers[gameName] = Timer(timeout, () {
      if (_frameReceived[gameName] != true) {
        final elapsed =
            DateTime.now().difference(_startTimes[gameName]!).inSeconds;
        DebugLogger().logCritical(
          LogCategory.watchdog,
          'GAME STUCK: $gameName',
          msg: 'Tidak ada frame dirender setelah ${elapsed}s. '
               'Kemungkinan: MIME .wasm salah, Ruffle tidak diinjeksi, '
               'WASM compile fail, WebGL unsupported, atau file game tidak lengkap.',
          ctx: {
            'game': gameName,
            'elapsed_s': elapsed,
            'frame_received': false,
          },
        );
      }
    });
  }

  static void frameHeartbeat(String gameName) {
    final now = DateTime.now();
    final wasReceived = _frameReceived[gameName] ?? false;
    _frameReceived[gameName] = true;
    _lastFrame[gameName] = now;

    if (!wasReceived) {
      _timers[gameName]?.cancel();
      _timers.remove(gameName);
      final start = _startTimes[gameName];
      final elapsed =
          start != null ? now.difference(start).inMilliseconds : 0;
      DebugLogger().logSuccess(
        LogCategory.watchdog,
        'FIRST FRAME: $gameName',
        msg: 'Game berhasil render dalam ${elapsed}ms',
        ctx: {'game': gameName, 'first_frame_ms': elapsed},
      );
    }
  }

  static void checkFrameGap(String gameName,
      {Duration threshold = const Duration(seconds: 8)}) {
    final last = _lastFrame[gameName];
    if (last == null) return;
    final gap = DateTime.now().difference(last);
    if (gap > threshold) {
      DebugLogger().logWarn(
        LogCategory.watchdog,
        'FRAME GAP: $gameName',
        msg: 'Tidak ada frame ${gap.inSeconds}s — game kemungkinan freeze.',
        ctx: {'game': gameName, 'gap_s': gap.inSeconds},
      );
    }
  }

  static void cancel(String gameName) {
    _timers[gameName]?.cancel();
    _timers.remove(gameName);
  }

  static void stop(String gameName) {
    cancel(gameName);
    _frameReceived.remove(gameName);
    _startTimes.remove(gameName);
    _lastFrame.remove(gameName);
    DebugLogger().logInfo(LogCategory.watchdog, 'Watchdog STOP: $gameName');
  }

  static void cancelAll() {
    for (final t in _timers.values) { t.cancel(); }
    _timers.clear();
  }
}
