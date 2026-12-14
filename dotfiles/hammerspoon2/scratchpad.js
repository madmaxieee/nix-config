// Scratchpad windows: toggle a window between "focused on the current
// AeroSpace workspace" and "minimized", launching it first if needed.

/** @param {string} s */
function shellQuote(s) {
  return `'${String(s).replace(/'/g, `'\\''`)}'`;
}

/**
 * Run a shell command with Hammerspoon 2's PATH (Nix profile, Homebrew, ...).
 * @param {string} command
 */
function shell(command) {
  const path = globalThis.PATH || hs.appinfo.environment.PATH || "";
  return hs.task.shell(`PATH=${shellQuote(path)} ${command}`);
}

/** @param {HSWindow} win */
async function moveWindowToCurrentWorkspace(win) {
  try {
    await shell(
      `~/.config/aerospace/move_window_to_current_workspace.sh ${win.id}`,
    );
  } catch (error) {
    console.error(
      `scratchpad: failed to move window ${win.id} to current workspace: ${error.message} (stderr=${JSON.stringify((error.stderr || "").trim())})`,
    );
  }
}

/**
 * Use minimize instead of hiding the app, because AeroSpace doesn't work well
 * with windows of hidden apps.
 * @param {HSWindow} win
 */
function hideWindow(win) {
  win.minimize();
}

/**
 * @param {{
 *   findWindow: () => HSWindow | null | undefined,
 *   launch: () => unknown,
 *   hide: (win: HSWindow) => unknown,
 * }} opts
 */
async function toggleScratchpad(opts) {
  const win = opts.findWindow();
  if (!win) {
    await opts.launch();
    return;
  }

  const focused = hs.window.focusedWindow();
  if (focused && focused.id === win.id) {
    await opts.hide(win);
  } else {
    await moveWindowToCurrentWorkspace(win);
    win.focus();
    win.unminimize(); // noop if not minimized
  }
}

/**
 * Toggle the main window of an app as a scratchpad.
 * @param {string} appName Application name or bundle ID (contains a ".").
 */
function toggleAppScratchpad(appName) {
  const isBundleID = appName.includes(".");
  return toggleScratchpad({
    findWindow: () => {
      const app = isBundleID
        ? hs.application.matchingBundleID(appName)
        : hs.application.matchingName(appName);
      return app?.mainWindow ?? null;
    },
    launch: async () => {
      if (isBundleID) {
        const ok = await hs.application.launchOrFocus(appName);
        if (!ok) {
          console.error(`scratchpad: failed to launch ${appName}`);
        }
      } else {
        // hs.application.launchOrFocus only accepts bundle IDs.
        await shell(`open -a ${shellQuote(appName)}`).catch((error) => {
          console.error(
            `scratchpad: failed to launch ${appName}: ${error.message}`,
          );
        });
      }
    },
    hide: hideWindow,
  });
}

/** @type {Set<string>} */
const hideOnCmdWApps = new Set();

/**
 * Make Cmd+W minimize the app's last window instead of closing it (so the app
 * keeps working as a scratchpad), and Cmd+Shift+W always close the focused
 * window.
 * @param {string} appKey Application name or bundle ID.
 */
function hideOnCmdW(appKey) {
  if (hideOnCmdWApps.has(appKey)) {
    return;
  }
  hideOnCmdWApps.add(appKey);

  const { appBind } = require("./app-watch");
  appBind(appKey, ["cmd"], "w", (app) => {
    const windows = app.allWindows;
    if (windows.length === 1) {
      hideWindow(app.mainWindow ?? windows[0]);
    } else {
      app.focusedWindow?.close();
    }
  });
  appBind(appKey, ["cmd", "shift"], "w", (app) => {
    app.focusedWindow?.close();
  });
}

const KITTY = "net.kovidgoyal.kitty";

/**
 * Toggle a kitty window with the given title, launching `command` in a new
 * kitty (single-instance) window if it doesn't exist.
 * @param {string} title
 * @param {string} command Shell command to run inside kitty.
 */
function toggleKittyScratchpad(title, command) {
  return toggleScratchpad({
    findWindow: () =>
      hs.application.matchingBundleID(KITTY)?.getWindow(title) ?? null,
    launch: () => {
      // Detach kitty: when no instance is running, this process *is* kitty.
      shell(
        `kitty --single-instance --title=${shellQuote(title)} ${command} >/dev/null 2>&1 &`,
      ).catch((error) => {
        console.error(
          `scratchpad: failed to launch kitty "${title}": ${error.message}`,
        );
      });
    },
    hide: hideWindow,
  });
}

/**
 * @typedef {Object} Scratchpad
 * @property {typeof toggleScratchpad} toggleScratchpad
 * @property {typeof toggleAppScratchpad} toggleAppScratchpad
 * @property {typeof toggleKittyScratchpad} toggleKittyScratchpad
 * @property {typeof hideWindow} hideWindow
 * @property {typeof hideOnCmdW} hideOnCmdW
 * @property {typeof moveWindowToCurrentWorkspace} moveWindowToCurrentWorkspace
 */

/** @type {Scratchpad} */
module.exports = {
  toggleScratchpad,
  toggleAppScratchpad,
  toggleKittyScratchpad,
  hideWindow,
  hideOnCmdW,
  moveWindowToCurrentWorkspace,
};
