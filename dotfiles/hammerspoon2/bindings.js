// App-scoped bindings (only active while the matching app is frontmost).

const config = require("./config");
const scratchpad = require("./scratchpad");
const { appBind, appMatches } = require("./app-watch");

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
