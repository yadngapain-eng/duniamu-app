
// ============================================================
// GAME WIN DETECTOR + AUTO REWARD BRIDGE
// ============================================================
(function() {
  if (window.__duniamuWinBridge) return;
  window.__duniamuWinBridge = true;

  var winReported = false;

  function reportWin(reason) {
    if (winReported) return;
    winReported = true;
    try {
      if (window.GameWinBridge && window.GameWinBridge.postMessage) {
        window.GameWinBridge.postMessage(JSON.stringify({
          event: 'GAME_WIN',
          reason: reason || 'detected',
          game: document.title || 'unknown',
          url: location.href
        }));
      }
    } catch (e) {}
  }

  // --- Deteksi umum ---
  // 1. Cek judul / DOM untuk kata "win", "victory", "you win"
  var checkTimer = setInterval(function() {
    try {
      var bodyText = document.body ? document.body.innerText.toLowerCase() : '';
      if (bodyText.indexOf('you win') >= 0 ||
          bodyText.indexOf('victory') >= 0 ||
          bodyText.indexOf('you won') >= 0 ||
          bodyText.indexOf('game over') >= 0 && bodyText.indexOf('win') >= 0) {
        reportWin('text_detected');
        clearInterval(checkTimer);
      }
      // Cek canvas game yang mungkin menampilkan skor tinggi
      var canvases = document.querySelectorAll('canvas');
      for (var i = 0; i < canvases.length; i++) {
        if (canvases[i].width > 0 && canvases[i].height > 0) {
          // Tidak bisa baca pixel langsung, tapi bisa cek elemen sekitar
        }
      }
    } catch(e) {}
  }, 3000);

  // 2. Override console.log untuk menangkap log kemenangan
  var origLog = console.log;
  console.log = function() {
    var msg = Array.prototype.slice.call(arguments).join(' ');
    if (/win|victory|game.?over|you.?won/i.test(msg)) {
      reportWin('console_log');
    }
    origLog.apply(console, arguments);
  };

  // 3. Dengarkan custom event yang mungkin dikirim game
  window.addEventListener('game:win', function(e) { reportWin('custom_event'); });
  window.addEventListener('game:over', function(e) { reportWin('custom_event'); });

  // 4. Hook ke game engine tertentu (Cocos, Phaser, dll)
  // Cocos: cc.game.on('game_over')
  if (window.cc && window.cc.game && window.cc.game.on) {
    try { window.cc.game.on('game_over', function() { reportWin('cocos_game_over'); }); } catch(e) {}
  }
  // Phaser: scene.events.on('gameover')
  if (window.Phaser && window.Phaser.Scene) {
    // Hook via prototype
    try {
      var orig = window.Phaser.Scene.prototype.events;
      if (orig && orig.on) {
        // Biarkan game sendiri yang memicu
      }
    } catch(e) {}
  }

  // 5. Expose manual function untuk testing
  window.__duniamuReportWin = function() { reportWin('manual_test'); };

  console.log('[Duniamu] Win bridge ready');
})();
