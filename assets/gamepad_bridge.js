window.__duniamuGamepad = {
  press: function(key) { document.dispatchEvent(new KeyboardEvent('keydown', {key: key, bubbles: true})); },
  release: function(key) { document.dispatchEvent(new KeyboardEvent('keyup', {key: key, bubbles: true})); }
};