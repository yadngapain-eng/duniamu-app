enum GameEngine {
  unityWebGL, godot, flashRuffle, flashPure, pixijs, phaser,
  cocos, layaair, gdevelop, html5Canvas, unknown
}

class GameEngineDetector {
  static GameEngine detect(String html) {
    final s = html.toLowerCase();
    if (s.contains('unitywebgl') || s.contains('unityloader') || s.contains('window.module.unityversion')) return GameEngine.unityWebGL;
    if (s.contains('godot') || s.contains('window.engine')) return GameEngine.godot;
    if (s.contains('ruffle')) return GameEngine.flashRuffle;
    if (s.contains('.swf')) return GameEngine.flashPure;
    if (s.contains('pixi')) return GameEngine.pixijs;
    if (s.contains('phaser')) return GameEngine.phaser;
    if (s.contains('cocos')) return GameEngine.cocos;
    if (s.contains('laya')) return GameEngine.layaair;
    if (s.contains('gdevelop')) return GameEngine.gdevelop;
    if (s.contains('canvas')) return GameEngine.html5Canvas;
    return GameEngine.unknown;
  }

  static bool isLikelyUnsupported(GameEngine e, int fileSizeBytes) {
    if (e == GameEngine.unityWebGL && fileSizeBytes > 30 * 1024 * 1024) return true; // >30MB
    if (e == GameEngine.flashPure) return true; // AS3 mungkin tidak kompatibel
    return false;
  }

  static String warningFor(GameEngine e) {
    switch (e) {
      case GameEngine.unityWebGL:
        return 'Game Unity WebGL berukuran besar. Mungkin tidak berjalan di perangkat dengan RAM terbatas.';
      case GameEngine.flashPure:
        return 'Game Flash ini mungkin menggunakan ActionScript 3 yang belum sepenuhnya didukung Ruffle.';
      default:
        return '';
    }
  }
}
