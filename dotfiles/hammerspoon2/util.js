// Shared helpers.

/** @param {string} s */
function shellQuote(s) {
  return `'${String(s).replace(/'/g, `'\\''`)}'`;
}

/**
 * Run a shell command with Hammerspoon 2's PATH (Nix profile, Homebrew, ...).
 * PATH is exported so every command of a pipeline/list sees it.
 * @param {string} command
 */
function shell(command) {
  const path = globalThis.PATH || hs.appinfo.environment.PATH || "";
  return hs.task.shell(`export PATH=${shellQuote(path)}; ${command}`);
}

/** @param {string} appKey Application name or bundle ID (contains a "."). */
function isBundleID(appKey) {
  return appKey.includes(".");
}

/**
 * Find a running application by name or bundle ID.
 * @param {string} appKey
 */
function findApp(appKey) {
  return isBundleID(appKey)
    ? hs.application.matchingBundleID(appKey)
    : hs.application.matchingName(appKey);
}

/**
 * Launch an application, or focus it if it's already running.
 * @param {string} appKey Application name or bundle ID.
 */
async function launchOrFocusApp(appKey) {
  if (isBundleID(appKey)) {
    const ok = await hs.application.launchOrFocus(appKey);
    if (!ok) {
      console.error(`launchOrFocusApp: failed to launch ${appKey}`);
    }
    return;
  }
  // hs.application.launchOrFocus only accepts bundle IDs.
  await shell(`open -a ${shellQuote(appKey)}`).catch((error) => {
    console.error(
      `launchOrFocusApp: failed to launch ${appKey}: ${error.message}`,
    );
  });
}

/**
 * @typedef {Object} Util
 * @property {typeof shellQuote} shellQuote
 * @property {typeof shell} shell
 * @property {typeof isBundleID} isBundleID
 * @property {typeof findApp} findApp
 * @property {typeof launchOrFocusApp} launchOrFocusApp
 */

/** @type {Util} */
module.exports = { shellQuote, shell, isBundleID, findApp, launchOrFocusApp };
