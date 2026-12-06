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

function findMacism() {
  const searchPath = globalThis.PATH || hs.appinfo.environment.PATH || "";
  for (const dir of searchPath.split(":")) {
    if (!dir) {
      continue;
    }
    const candidate = `${dir}/macism`;
    // hs.fs.isFile uses lstat, so resolve symlinks (e.g. Nix profile bins) first.
    const resolved = hs.fs.pathToAbsolute(candidate);
    if (resolved && hs.fs.isFile(resolved)) {
      return candidate;
    }
  }
  return null;
}

// macism v4.0.0 auto-starts `macism --serve` on first invocation (no launchd
// agent needed); run `pkill -f 'macism --serve'` after a Nix upgrade of
// macism so callers don't keep talking to the old Nix store binary.
const macismBin = findMacism();
if (!macismBin) {
  console.error("Caps Lock: macism executable not found on PATH");
}

let inFlightTarget = null;
let pendingTarget = null;

function selectInputSource(target) {
  if (!macismBin) {
    console.error(
      `Caps Lock: macism not found on PATH; cannot select ${target}`,
    );
    return;
  }

  inFlightTarget = target;
  hs.task
    .runAsync(macismBin, [target])
    .then(({ exitCode, stdout, stderr }) => {
      const out = (stdout || "").trim();
      const err = (stderr || "").trim();
      if (exitCode !== 0 || out !== "" || err !== "") {
        console.warn(
          `Caps Lock: macism ${target} exited ${exitCode} (stdout=${JSON.stringify(out)} stderr=${JSON.stringify(err)})`,
        );
      }
    })
    .catch((error) => {
      const out = (error.stdout || "").trim();
      const err = (error.stderr || "").trim();
      if (error.reason === "launchFailed") {
        console.error(
          `Caps Lock: could not start macism task for ${target}: ${error.message}`,
        );
        pendingTarget = null;
      } else {
        console.error(
          `Caps Lock: macism ${target} failed (exitCode=${error.exitCode} reason=${error.reason} stdout=${JSON.stringify(out)} stderr=${JSON.stringify(err)})`,
        );
      }
    })
    .finally(() => {
      const nextTarget = pendingTarget;
      pendingTarget = null;
      inFlightTarget = null;
      if (nextTarget) {
        selectInputSource(nextTarget);
      }
    });
}

function toggle() {
  if (inFlightTarget !== null) {
    const base = pendingTarget || inFlightTarget;
    pendingTarget = base === ABC ? lastCjk : ABC;
    return;
  }
  const current = rememberInputSource();
  const target = current === ABC ? lastCjk : ABC;
  selectInputSource(target);
}

// Kanata sends F20 from the built-in Caps Lock key.
const hotkey = hs.hotkey.bind([], "f20", toggle);

/**
 * @typedef {Object} InputSource
 * @property {typeof hotkey} hotkey
 * @property {typeof toggle} toggle
 * @property {typeof rememberInputSource} rememberInputSource
 * @property {typeof selectInputSource} selectInputSource
 */

/** @type {InputSource} */
module.exports = {
  hotkey,
  toggle,
  rememberInputSource,
  selectInputSource,
};
