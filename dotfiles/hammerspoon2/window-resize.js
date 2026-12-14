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
 * @typedef {Object} WindowResize
 * @property {typeof tryResizeWindow} tryResizeWindow
 * @property {typeof tryResizeScriptKitty} tryResizeScriptKitty
 * @property {typeof tryResizeScratchPad} tryResizeScratchPad
 */

/** @type {WindowResize} */
module.exports = {
  tryResizeWindow,
  tryResizeScriptKitty,
  tryResizeScratchPad,
};
