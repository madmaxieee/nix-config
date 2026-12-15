const config = require("./config");
const scratchpad = require("./scratchpad");
const focus = require("./focus");
const aerospace = require("./aerospace");
const leaderMode = require("./leader-mode");
const { appBind, appMatches } = require("./app-watch");
const { shell, shellQuote, findApp, launchOrFocusApp } = require("./util");
const { tryCenterWindow } = require("./window-resize");

const leaderBind = leaderMode.bind;

// ---------------------------------------------------------------------------
// Shift+Space leader bindings
// ---------------------------------------------------------------------------

leaderBind([], "escape", () => leaderMode.exit());

aerospace.setup(leaderBind);

if (config.message_app) {
  const messageApp = config.message_app;
  leaderBind([], "m", () => scratchpad.toggleAppScratchpad(messageApp));
}

if (config.ai_app) {
  const aiApp = config.ai_app;
  leaderBind([], "g", () => focus.toggleAppFocus(aiApp));
}

if (config.todo_app) {
  const todoApp = config.todo_app;
  leaderBind([], "t", () => scratchpad.toggleAppScratchpad(todoApp));
}

leaderBind([], "n", () =>
  scratchpad.toggleKittyScratchpad(
    "obsidian",
    shellQuote(`${hs.appinfo.configDir}/quick-obsidian.sh`),
  ),
);

// open new browser windows
if (config.browser) {
  const browser = config.browser;
  /** @param {string[]} mods */
  const newBrowserWindow = (mods) => {
    const app = findApp(browser);
    if (!app) {
      return launchOrFocusApp(browser);
    }
    hs.eventtap.keyStroke(mods, "n", app);
  };
  leaderBind([], "b", () => newBrowserWindow(["cmd"]));
  // incognito
  leaderBind(["shift"], "b", () => newBrowserWindow(["cmd", "shift"]));
}

// new terminal instance
if (config.terminal_app === "kitty") {
  leaderBind([], "return", () =>
    shell("kitty --single-instance --working-directory ~ >/dev/null 2>&1 &"),
  );
} else if (config.terminal_app) {
  const terminal = config.terminal_app;
  leaderBind([], "return", () => {
    const app = findApp(terminal);
    if (!app?.mainWindow) {
      return launchOrFocusApp(terminal);
    }
    hs.eventtap.keyStroke(["cmd"], "n", app);
  });
}

function focusedWindow() {
  return hs.application.frontmost()?.focusedWindow ?? null;
}

/**
 * Grow/shrink the window around its center, keeping its aspect ratio.
 * @param {HSWindow | null} win
 * @param {number} deltaRatio
 */
function relativeResizeKeepAspect(win, deltaRatio) {
  const frame = win?.frame;
  if (!frame) {
    return;
  }
  const w = frame.w * (1 + deltaRatio);
  const h = frame.h * (1 + deltaRatio);
  const x = frame.x - (w - frame.w) / 2;
  const y = frame.y - (h - frame.h) / 2;
  win.frame = new HSRect(x, y, w, h);
}

const repeatable = { repeatable: true };
leaderBind(
  [],
  "-",
  () => relativeResizeKeepAspect(focusedWindow(), -0.1),
  repeatable,
);
leaderBind(
  [],
  "=",
  () => relativeResizeKeepAspect(focusedWindow(), 0.1),
  repeatable,
);
leaderBind(
  ["shift"],
  "=",
  () => relativeResizeKeepAspect(focusedWindow(), 0.1),
  repeatable,
);

// resize + center floating windows (tiled windows are left alone)
leaderBind([], "c", async () => {
  const win = focusedWindow();
  if (!win || (await aerospace.isManaged(win.id))) {
    return;
  }
  tryCenterWindow(win);
});
leaderBind(["shift"], "c", () => focusedWindow()?.centerOnScreen());

// ---------------------------------------------------------------------------
// Lock mode (Ctrl+Cmd+Shift+Space) to avoid triggering Shift+Space
// ---------------------------------------------------------------------------

const LOCK_MODS = ["ctrl", "cmd", "shift"];
const lockMode = hs.hotkey.createModal(LOCK_MODS, "space");
lockMode.onEnter = () => {
  hs.ui.alert("entered lock mode");
  // Shadows the leader key (see leader-mode.js); hotkeys can't be bound twice.
  leaderMode.setLocked(true);
};
lockMode.onExit = () => {
  leaderMode.setLocked(false);
  hs.ui.alert("exited lock mode");
};
lockMode.bind(LOCK_MODS, "space", () => lockMode.exit());

// ---------------------------------------------------------------------------
// App-scoped bindings (only active while the matching app is frontmost)
// ---------------------------------------------------------------------------

if (config.message_app) {
  scratchpad.hideOnCmdW(config.message_app);
}

if (config.todo_app) {
  scratchpad.hideOnCmdW(config.todo_app);
}

// Apply hideOnCmdW to all Chrome PWAs (except Cider V).
const PWA_BUNDLE_ID_PREFIX = "com.google.Chrome.app.";
const PWA_EXCLUDED_NAMES = new Set(["Cider V"]);

/** @param {HSApplication | null} app */
function maybeHideOnCmdW(app) {
  const bundleID = app?.bundleID;
  if (!bundleID?.startsWith(PWA_BUNDLE_ID_PREFIX)) {
    return;
  }
  // The name may not be known yet while launching; didLaunch retries.
  if (!app.name || PWA_EXCLUDED_NAMES.has(app.name)) {
    return;
  }
  // Already handled by name above; binding twice would clash.
  if (
    [config.message_app, config.todo_app].some(
      (appKey) => appKey && appMatches(app, appKey),
    )
  ) {
    return;
  }
  scratchpad.hideOnCmdW(bundleID);
}

hs.application.on("willLaunch", maybeHideOnCmdW);
hs.application.on("didLaunch", maybeHideOnCmdW);
// Also cover PWAs that were already running when the config (re)loaded.
hs.application.runningApplications().forEach(maybeHideOnCmdW);

appBind("Google Chrome", ["cmd"], "s", (app) => {
  // expand/collapse vertical tab bar
  hs.eventtap.keyStroke(["cmd", "shift"], "l", app);
});

appBind("Ardia", ["cmd"], "s", (app) => {
  hs.eventtap.keyStroke(["cmd", "shift"], "f", app);
});
