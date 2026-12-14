// Toggle focus between an app and whichever window was focused before it.

const { findApp, launchOrFocusApp } = require("./util");

/** @type {Map<string, number>} app key -> ID of the previously focused window */
const previousWindowIds = new Map();

/**
 * Focus the app, or, if it's already focused, go back to the window that was
 * focused before it.
 * @param {string} appName Application name or bundle ID.
 */
async function toggleAppFocus(appName) {
  const focused = hs.window.focusedWindow();
  const app = findApp(appName);

  if (focused && app && focused.pid === app.pid) {
    const previousId = previousWindowIds.get(appName);
    const previous = previousId != null ? hs.window.forID(previousId) : null;
    previous?.focus();
    return;
  }

  if (focused) {
    previousWindowIds.set(appName, focused.id);
  } else {
    previousWindowIds.delete(appName);
  }
  await launchOrFocusApp(appName);
}

/**
 * @typedef {Object} Focus
 * @property {typeof toggleAppFocus} toggleAppFocus
 */

/** @type {Focus} */
module.exports = { toggleAppFocus };
