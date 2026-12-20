const ABC = "com.apple.keylayout.ABC";
const SHUANGPIN = "com.apple.inputmethod.TCIM.Shuangpin";
const CJK_SOURCES = new Set([
  SHUANGPIN,
  "com.siansiansu.inputmethod.TaigiKeyboard",
  "com.nyanako.inputmethod.shanjie.shanjie.zhuyin",
]);

const SETTINGS_KEY = "lastCJKInputSource";
let lastCjk = hs.userdefaults.get(SETTINGS_KEY);
if (!CJK_SOURCES.has(lastCjk)) {
  lastCjk = SHUANGPIN;
}

function rememberInputSource() {
  const current = hs.keycodes.currentSourceID();
  if (CJK_SOURCES.has(current) && current !== lastCjk) {
    lastCjk = current;
    hs.userdefaults.set(SETTINGS_KEY, current);
  }
  return current;
}

// Remember the last CJK input source even when it was selected from the input menu.
hs.keycodes.on("change", rememberInputSource);
rememberInputSource();

function toggle() {
  const current = rememberInputSource();
  const target = current === ABC ? lastCjk : ABC;
  if (!hs.keycodes.setSourceID(target)) {
    console.error(`Caps Lock: could not select input source ${target}`);
  }
}

// Kanata sends F20 from the built-in Caps Lock key.
const hotkey = hs.hotkey.bind([], "f20", toggle);

/**
 * @typedef {Object} InputSource
 * @property {typeof hotkey} hotkey
 * @property {typeof toggle} toggle
 * @property {typeof rememberInputSource} rememberInputSource
 */

/** @type {InputSource} */
module.exports = {
  hotkey,
  toggle,
  rememberInputSource,
};
