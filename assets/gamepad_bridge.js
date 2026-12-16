
(function(){
  if (window.__duniamuGamepadReady) return;
  window.__duniamuGamepadReady = true;
  var MAP = {
    buttons: {0:'Space',1:'Escape',2:'KeyX',3:'KeyY',4:'KeyQ',5:'KeyE',
              8:'ShiftLeft',9:'Enter',12:'ArrowUp',13:'ArrowDown',14:'ArrowLeft',15:'ArrowRight'},
    axes: {0:{neg:'ArrowLeft',pos:'ArrowRight',dz:0.35},
           1:{neg:'ArrowUp',  pos:'ArrowDown', dz:0.35}}
  };
  var KEYCODE = {ArrowLeft:37,ArrowUp:38,ArrowRight:39,ArrowDown:40,
                 Space:32,Enter:13,Escape:27,ShiftLeft:16};
  function fire(type,key){
    var ev; try{ ev=new KeyboardEvent(type,{key:key,code:key,bubbles:true,cancelable:true,view:window}); }
    catch(e){ ev=document.createEvent('Event'); ev.initEvent(type,true,true); ev.key=key; ev.code=key; }
    try{ Object.defineProperty(ev,'keyCode',{get:function(){return KEYCODE[key]||0;}});
         Object.defineProperty(ev,'which',{get:function(){return KEYCODE[key]||0;}});
         Object.defineProperty(ev,'charCode',{get:function(){return KEYCODE[key]||0;}}); }catch(e){}
    var ts=[window,document,document.body,document.querySelector('canvas'),document.querySelector('iframe')];
    for(var i=0;i<ts.length;i++){try{ts[i]&&ts[i].dispatchEvent(ev);}catch(e){}}
  }
  function press(k){fire('keydown',k);} function release(k){fire('keyup',k);}
  window.__duniamuGamepad={press:press,release:release,
    setMap:function(m){if(m&&m.buttons)MAP.buttons=m.buttons;if(m&&m.axes)MAP.axes=m.axes;}};
  var pb={},pa={};
  function poll(){
    try{
      var pads=navigator.getGamepads?navigator.getGamepads():[];
      for(var p=0;p<pads.length;p++){
        var pad=pads[p]; if(!pad)continue;
        for(var i=0;i<pad.buttons.length;i++){
          var key=MAP.buttons[i]; if(!key)continue;
          var dn=pad.buttons[i].pressed||pad.buttons[i].value>0.5, id=p+':'+i;
          if(dn&&!pb[id]){press(key);pb[id]=true;} else if(!dn&&pb[id]){release(key);pb[id]=false;}
        }
        for(var a=0;a<pad.axes.length;a++){
          var cfg=MAP.axes[a]; if(!cfg)continue; var v=pad.axes[a];
          var nId=p+':ax'+a+'neg', pId=p+':ax'+a+'pos';
          if(v<-cfg.dz){ if(!pa[nId]){press(cfg.neg);pa[nId]=true;} if(pa[pId]){release(cfg.pos);pa[pId]=false;} }
          else if(v>cfg.dz){ if(!pa[pId]){press(cfg.pos);pa[pId]=true;} if(pa[nId]){release(cfg.neg);pa[nId]=false;} }
          else { if(pa[nId]){release(cfg.neg);pa[nId]=false;} if(pa[pId]){release(cfg.pos);pa[pId]=false;} }
        }
      }
    }catch(e){}
    requestAnimationFrame(poll);
  }
  requestAnimationFrame(poll);
  function mkOverlay(){
    if(document.getElementById('__dm_pad'))return;
    var w=document.createElement('div'); w.id='__dm_pad';
    w.style.cssText='position:fixed;inset:0;pointer-events:none;z-index:2147483647;font-family:sans-serif';
    var t=document.createElement('div'); t.textContent='🎮';
    t.style.cssText='position:absolute;top:8px;left:8px;width:36px;height:36px;border-radius:50%;background:rgba(0,0,0,.55);color:#fff;display:flex;align-items:center;justify-content:center;pointer-events:auto;font-size:18px;user-select:none';
    w.appendChild(t);
    var L=document.createElement('div'); L.style.cssText='position:absolute;inset:0;display:block';
    function mk(label,key,css){
      var b=document.createElement('div'); b.textContent=label;
      b.style.cssText='position:absolute;display:flex;align-items:center;justify-content:center;color:#fff;background:rgba(0,0,0,.45);border:2px solid rgba(255,255,255,.5);border-radius:50%;pointer-events:auto;user-select:none;touch-action:none;font-weight:bold;'+css;
      b.addEventListener('pointerdown',function(e){e.preventDefault();press(key);});
      ['pointerup','pointercancel','pointerleave'].forEach(function(ev){
        b.addEventListener(ev,function(e){e.preventDefault();release(key);});});
      return b;
    }
    var S=54;
    L.appendChild(mk('▲','ArrowUp','width:'+S+'px;height:'+S+'px;left:74px;bottom:150px'));
    L.appendChild(mk('▼','ArrowDown','width:'+S+'px;height:'+S+'px;left:74px;bottom:42px'));
    L.appendChild(mk('◀','ArrowLeft','width:'+S+'px;height:'+S+'px;left:18px;bottom:96px'));
    L.appendChild(mk('▶','ArrowRight','width:'+S+'px;height:'+S+'px;left:130px;bottom:96px'));
    L.appendChild(mk('A','Space','width:64px;height:64px;right:70px;bottom:56px;background:rgba(229,57,53,.65)'));
    L.appendChild(mk('B','Escape','width:64px;height:64px;right:12px;bottom:120px;background:rgba(120,120,120,.6)'));
    t.addEventListener('pointerdown',function(e){e.preventDefault();e.stopPropagation();
      L.style.display=(L.style.display==='none')?'block':'none';});
    w.appendChild(L);
    (function attach(){document.body?document.body.appendChild(w):setTimeout(attach,100);})();
  }
  mkOverlay();
})();


// ===== ERROR CAPTURE BRIDGE =====
// Kirim semua JS error ke Flutter via JavaScriptChannel 'DuniaLog'
(function(){
  if (window.__duniamuLogBridgeReady) return;
  window.__duniamuLogBridgeReady = true;

  function send(level, msg, extra) {
    try {
      if (window.DuniaLog && window.DuniaLog.postMessage) {
        var payload = {
          level: level,
          message: String(msg).substring(0, 1500),
          url: location.href,
          extra: extra ? String(extra).substring(0, 500) : ""
        };
        window.DuniaLog.postMessage(JSON.stringify(payload));
      }
    } catch (e) {}
  }

  // 1. window.onerror — global JS errors
  window.addEventListener('error', function(e) {
    var msg = e.message || (e.error && e.error.message) || "Unknown JS error";
    var stack = (e.error && e.error.stack) || "";
    var src = (e.filename || "") + ":" + (e.lineno || 0) + ":" + (e.colno || 0);
    send("ERROR", "JS_ERROR: " + msg + " @ " + src, stack);
  }, true);

  // 2. Unhandled promise rejection
  window.addEventListener('unhandledrejection', function(e) {
    var r = e.reason;
    var msg = (r && (r.message || r.toString())) || "Unhandled rejection";
    var stack = (r && r.stack) || "";
    send("ERROR", "PROMISE_REJECT: " + msg, stack);
  });

  // 3. Override console.error / console.warn
  var _origErr = console.error;
  var _origWarn = console.warn;
  console.error = function() {
    var args = Array.prototype.slice.call(arguments);
    var msg = args.map(function(a){
      try { return typeof a === 'string' ? a : JSON.stringify(a); }
      catch(e){ return String(a); }
    }).join(" ");
    send("ERROR", "CONSOLE_ERR: " + msg);
    _origErr.apply(console, args);
  };
  console.warn = function() {
    var args = Array.prototype.slice.call(arguments);
    var msg = args.map(function(a){
      try { return typeof a === 'string' ? a : JSON.stringify(a); }
      catch(e){ return String(a); }
    }).join(" ");
    send("WARN", "CONSOLE_WARN: " + msg);
    _origWarn.apply(console, args);
  };

  // 4. Detect WASM compile errors (untuk Unity/Godot OOM)
  if (window.WebAssembly && WebAssembly.instantiateStreaming) {
    var _origInstantiate = WebAssembly.instantiateStreaming;
    WebAssembly.instantiateStreaming = function(promise, imports) {
      return _origInstantiate.call(this, promise, imports).catch(function(e){
        send("ERROR", "WASM_FAIL: " + (e.message || e),
             "Biasanya karena MIME type .wasm salah (harus application/wasm) " +
             "atau memori device tidak cukup");
        throw e;
      });
    };
  }

  // 5. Detect WebGL failure (Unity/3D games)
  try {
    var _c = document.createElement('canvas');
    var _gl = _c.getContext('webgl') || _c.getContext('experimental-webgl');
    if (!_gl) {
      send("ERROR", "WEBGL_UNSUPPORTED: WebView tidak mendukung WebGL. " +
           "Game 3D (Unity/Godot) akan blackscreen. " +
           "Gunakan SurfaceAndroidWebView + hardware acceleration.");
    }
  } catch (e) {
    send("ERROR", "WEBGL_CHECK_ERR: " + e.message);
  }

  // 6. Report ready
  send("INFO", "Game JS bridge ready: " + document.title);
})();


// ===== FRAME HEARTBEAT =====
(function(){
  if (window.__duniamuHeartbeatReady) return;
  window.__duniamuHeartbeatReady = true;

  function send(level, message, extra) {
    try {
      if (window.DuniaLog && window.DuniaLog.postMessage) {
        window.DuniaLog.postMessage(JSON.stringify({
          level: level,
          message: String(message).substring(0, 1000),
          extra: extra ? String(extra).substring(0, 300) : ""
        }));
      }
    } catch (e) {}
  }

  // 1. DOM_READY
  if (document.readyState === 'complete' || document.readyState === 'interactive') {
    setTimeout(function(){
      send("INFO", "DOM_READY", "body_children=" + (document.body ? document.body.children.length : 0));
    }, 200);
  } else {
    window.addEventListener('DOMContentLoaded', function(){
      send("INFO", "DOM_READY", "body_children=" + (document.body ? document.body.children.length : 0));
    });
  }

  // 2. First frame + regular heartbeat via RAF
  var firstFrameSent = false;
  var frameCount = 0;
  var startTime = Date.now();
  var lastHeartbeat = 0;
  var origRAF = window.requestAnimationFrame;

  window.requestAnimationFrame = function(cb) {
    return origRAF.call(window, function(t) {
      frameCount++;
      if (!firstFrameSent) {
        firstFrameSent = true;
        var canvas = document.querySelector('canvas');
        var cw = canvas ? canvas.width : 0;
        var ch = canvas ? canvas.height : 0;
        send("INFO", "FIRST_FRAME", 
             "canvas=" + (canvas ? cw + "x" + ch : "none") + 
             " body_children=" + (document.body ? document.body.children.length : 0));
      }
      var now = Date.now();
      if (now - lastHeartbeat > 3000) {
        lastHeartbeat = now;
        var elapsed = (now - startTime) / 1000;
        var fps = elapsed > 0 ? (frameCount / elapsed).toFixed(1) : "0";
        send("DEBUG", "FRAME_HEARTBEAT", "fps=" + fps + " frames=" + frameCount);
      }
      try { cb(t); } catch (e) { send("ERROR", "RAF_CALLBACK_ERR: " + e.message); throw e; }
    });
  };

  // 3. Also send heartbeat via setInterval (untuk game yang tidak pakai RAF)
  setInterval(function(){
    var now = Date.now();
    if (now - lastHeartbeat > 3000) {
      lastHeartbeat = now;
      var elapsed = (now - startTime) / 1000;
      send("DEBUG", "TIMER_HEARTBEAT",
           "elapsed=" + elapsed.toFixed(1) + "s frames=" + frameCount);
    }
  }, 5000);
})();
