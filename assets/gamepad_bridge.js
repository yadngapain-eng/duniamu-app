
(function(){
  if (window.__duniamuGamepadReady) return;
  window.__duniamuGamepadReady = true;

  // ---- Mapping default (bisa diubah per-game via window.__duniamuGamepad.setMap) ----
  var MAP = {
    buttons: {
      0:'Space', 1:'Escape', 2:'KeyX', 3:'KeyY',
      4:'KeyQ', 5:'KeyE', 8:'ShiftLeft', 9:'Enter',
      12:'ArrowUp', 13:'ArrowDown', 14:'ArrowLeft', 15:'ArrowRight'
    },
    axes: {
      0:{neg:'ArrowLeft', pos:'ArrowRight', dz:0.35},
      1:{neg:'ArrowUp',   pos:'ArrowDown',  dz:0.35}
    }
  };
  var KEYCODE = {ArrowLeft:37,ArrowUp:38,ArrowRight:39,ArrowDown:40,
                 Space:32,Enter:13,Escape:27,ShiftLeft:16};

  function fire(type, key){
    var ev;
    try {
      ev = new KeyboardEvent(type, {key:key, code:key, bubbles:true, cancelable:true, view:window});
    } catch(e) {
      ev = document.createEvent('Event');
      ev.initEvent(type, true, true);
      ev.key = key; ev.code = key;
    }
    try {
      Object.defineProperty(ev, 'keyCode', {get: function(){ return KEYCODE[key] || 0; }});
      Object.defineProperty(ev, 'which',   {get: function(){ return KEYCODE[key] || 0; }});
      Object.defineProperty(ev, 'charCode',{get: function(){ return KEYCODE[key] || 0; }});
    } catch(e){}
    var targets = [window, document, document.body,
                   document.querySelector('canvas'), document.querySelector('iframe')];
    for (var i=0;i<targets.length;i++){ try { targets[i] && targets[i].dispatchEvent(ev); } catch(e){} }
  }
  function press(k){ fire('keydown', k); }
  function release(k){ fire('keyup', k); }

  // API publik (kompatibel dengan kode Dart lama)
  window.__duniamuGamepad = {
    press: press, release: release,
    setMap: function(m){ if(m && m.buttons) MAP.buttons = m.buttons; if(m && m.axes) MAP.axes = m.axes; }
  };

  // ---- Polling gamepad fisik via W3C Gamepad API ----
  var prevBtn = {}, prevAxis = {};
  function poll(){
    try {
      var pads = navigator.getGamepads ? navigator.getGamepads() : [];
      for (var p=0; p<pads.length; p++){
        var pad = pads[p]; if (!pad) continue;
        // tombol
        for (var i=0; i<pad.buttons.length; i++){
          var key = MAP.buttons[i]; if (!key) continue;
          var down = pad.buttons[i].pressed || pad.buttons[i].value > 0.5;
          var id = p + ':' + i;
          if (down && !prevBtn[id]) { press(key); prevBtn[id] = true; }
          else if (!down && prevBtn[id]) { release(key); prevBtn[id] = false; }
        }
        // axis (stick kiri)
        for (var a=0; a<pad.axes.length; a++){
          var cfg = MAP.axes[a]; if (!cfg) continue;
          var v = pad.axes[a];
          var nId = p + ':ax' + a + 'neg', pId = p + ':ax' + a + 'pos';
          if (v < -cfg.dz) {
            if (!prevAxis[nId]) { press(cfg.neg); prevAxis[nId] = true; }
            if (prevAxis[pId])  { release(cfg.pos); prevAxis[pId] = false; }
          } else if (v > cfg.dz) {
            if (!prevAxis[pId]) { press(cfg.pos); prevAxis[pId] = true; }
            if (prevAxis[nId])  { release(cfg.neg); prevAxis[nId] = false; }
          } else {
            if (prevAxis[nId]) { release(cfg.neg); prevAxis[nId] = false; }
            if (prevAxis[pId]) { release(cfg.pos); prevAxis[pId] = false; }
          }
        }
      }
    } catch(e){}
    requestAnimationFrame(poll);
  }
  requestAnimationFrame(poll);

  // ---- Overlay kontrol sentuh (D-pad + A/B) ----
  function makeOverlay(){
    if (document.getElementById('__dm_pad')) return;
    var wrap = document.createElement('div');
    wrap.id = '__dm_pad';
    wrap.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:2147483647;font-family:sans-serif';

    var toggle = document.createElement('div');
    toggle.textContent = '🎮';
    toggle.style.cssText = 'position:absolute;top:8px;left:8px;width:36px;height:36px;border-radius:50%;' +
      'background:rgba(0,0,0,.55);color:#fff;display:flex;align-items:center;justify-content:center;' +
      'pointer-events:auto;font-size:18px;user-select:none';
    wrap.appendChild(toggle);

    var layer = document.createElement('div');
    layer.style.cssText = 'position:absolute;inset:0;display:block';

    function mkBtn(label, key, css){
      var b = document.createElement('div');
      b.textContent = label;
      b.style.cssText = 'position:absolute;display:flex;align-items:center;justify-content:center;' +
        'color:#fff;background:rgba(0,0,0,.45);border:2px solid rgba(255,255,255,.5);' +
        'border-radius:50%;pointer-events:auto;user-select:none;touch-action:none;font-weight:bold;' + css;
      b.addEventListener('pointerdown', function(e){ e.preventDefault(); press(key); });
      ['pointerup','pointercancel','pointerleave'].forEach(function(ev){
        b.addEventListener(ev, function(e){ e.preventDefault(); release(key); });
      });
      return b;
    }
    var S = 54;
    layer.appendChild(mkBtn('▲','ArrowUp',   'width:'+S+'px;height:'+S+'px;left:74px;bottom:150px'));
    layer.appendChild(mkBtn('▼','ArrowDown', 'width:'+S+'px;height:'+S+'px;left:74px;bottom:42px'));
    layer.appendChild(mkBtn('◀','ArrowLeft', 'width:'+S+'px;height:'+S+'px;left:18px;bottom:96px'));
    layer.appendChild(mkBtn('▶','ArrowRight','width:'+S+'px;height:'+S+'px;left:130px;bottom:96px'));

    layer.appendChild(mkBtn('A','Space',  'width:64px;height:64px;right:70px;bottom:56px;background:rgba(229,57,53,.65)'));
    layer.appendChild(mkBtn('B','Escape', 'width:64px;height:64px;right:12px;bottom:120px;background:rgba(120,120,120,.6)'));

    toggle.addEventListener('pointerdown', function(e){
      e.preventDefault(); e.stopPropagation();
      layer.style.display = (layer.style.display === 'none') ? 'block' : 'none';
    });

    wrap.appendChild(layer);
    var attach = function(){
      if (document.body) { document.body.appendChild(wrap); }
      else { setTimeout(attach, 100); }
    };
    attach();
  }
  makeOverlay();
})();
