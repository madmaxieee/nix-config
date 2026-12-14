// Resize + center floating windows on behalf of AeroSpace's on-window-detected
// hooks, e.g. `echo "TryResizeScratchPad($AEROSPACE_WINDOW_ID)" | hs2 --no-prompt`.

const MAX_RESIZE_RETRIES = 10;

/**
 * @param {number} winId
 * @param {{app?: string, title?: string | string[]}} match
 * @param {{width: number, height: number}} size
 */
function tryResizeWindow(winId, match, size) {
  const win = hs.window.forID(winId);
  if (!win) {
    return;
  }

  if (match.title !== undefined) {
    const titles = Array.isArray(match.title) ? match.title : [match.title];
    if (!titles.includes(win.title)) {
      return;
    }
  }

  if (match.app !== undefined) {
    if (win.application?.name !== match.app) {
      return;
    }
  }

  const target = new HSSize(size.width, size.height);
  const hasTargetSize = () => win.size?.equals(target) ?? false;

  if (hasTargetSize()) {
    win.centerOnScreen();
    return;
  }

  for (let tries = 0; !hasTargetSize() && tries < MAX_RESIZE_RETRIES; tries++) {
    win.size = target;
    hs.timer.usleep(100 * 1000);
    win.centerOnScreen();
  }
}

function tryResizeScriptKitty(winId) {
  tryResizeWindow(
    winId,
    { app: "kitty", title: "script kitty" },
    { width: 900, height: 600 },
  );
}

function tryResizeScratchPad(winId) {
  tryResizeWindow(
    winId,
    { app: "kitty", title: ["scratch pad", "obsidian"] },
    { width: 1200, height: 800 },
  );
}

/**
 * Resize a window to `w`x`h` (default 1350x900) and center it on its screen.
 * @param {HSWindow | number | null | undefined} winOrWinId
 * @param {number} [w]
 * @param {number} [h]
 */
function tryCenterWindow(winOrWinId, w, h) {
  const win =
    typeof winOrWinId === "number" ? hs.window.forID(winOrWinId) : winOrWinId;
  if (!win) {
    return;
  }
  if (!(w && h)) {
    w = 1350;
    h = 900;
  }

  const target = new HSSize(w, h);
  const hasTargetSize = () => win.size?.equals(target) ?? false;

  if (hasTargetSize()) {
    win.centerOnScreen();
    return;
  }

  for (let tries = 0; !hasTargetSize() && tries < MAX_RESIZE_RETRIES; tries++) {
    win.size = target;
    hs.timer.usleep(100 * 1000);
    win.centerOnScreen();
  }
}

/**
 * @typedef {Object} WindowResize
 * @property {typeof tryResizeWindow} tryResizeWindow
 * @property {typeof tryResizeScriptKitty} tryResizeScriptKitty
 * @property {typeof tryResizeScratchPad} tryResizeScratchPad
 * @property {typeof tryCenterWindow} tryCenterWindow
 */

/** @type {WindowResize} */
module.exports = {
  tryResizeWindow,
  tryResizeScriptKitty,
  tryResizeScratchPad,
  tryCenterWindow,
};
