// App-scoped hotkeys and activation hooks.
//
// Hotkeys registered with `appBind` are only enabled while a matching app is
// frontmost, so the key combination behaves normally in every other app.
// Apps are matched by name or bundle ID.

/**
 * @typedef {Object} AppHandler
 * @property {() => void} enable
 * @property {() => void} disable
 */

/** @type {Map<string, AppHandler[]>} */
const handlers = new Map();

/**
 * @param {HSApplication | null | undefined} app
 * @param {string} appKey Application name or bundle ID.
 */
function appMatches(app, appKey) {
  return !!app && (app.name === appKey || app.bundleID === appKey);
}

/**
 * @param {string} appKey
 * @param {AppHandler} handler
 */
function addHandler(appKey, handler) {
  if (!handlers.has(appKey)) {
    handlers.set(appKey, []);
  }
  handlers.get(appKey).push(handler);
  if (appMatches(hs.application.frontmost(), appKey)) {
    handler.enable();
  }
}

/**
 * Bind a hotkey that only fires while the given app is frontmost.
 * @param {string} appKey Application name or bundle ID.
 * @param {string[]} mods
 * @param {string} key
 * @param {(app: HSApplication) => unknown} fn
 */
function appBind(appKey, mods, key, fn) {
  const hotkey = hs.hotkey.create(mods, key, () => {
    const app = hs.application.frontmost();
    if (!appMatches(app, appKey)) {
      return;
    }
    Promise.resolve()
      .then(() => fn(app))
      .catch((error) =>
        console.error(
          `app-watch: ${appKey} ${[...mods, key].join("+")}: ${error?.stack || error}`,
        ),
      );
  });
  if (!hotkey) {
    console.error(
      `app-watch: failed to create hotkey ${[...mods, key].join("+")} for ${appKey}`,
    );
    return;
  }
  addHandler(appKey, {
    enable: () => {
      if (!hotkey.isEnabled()) {
        hotkey.enable();
      }
    },
    disable: () => hotkey.disable(),
  });
}

/**
 * Run `fn` whenever the given app becomes frontmost.
 * @param {string} appKey Application name or bundle ID.
 * @param {(app: HSApplication) => void} fn
 */
function onActivated(appKey, fn) {
  addHandler(appKey, {
    enable: () => {
      const app = hs.application.frontmost();
      if (appMatches(app, appKey)) {
        fn(app);
      }
    },
    disable: () => {},
  });
}

/**
 * Run `fn` whenever the given app stops being frontmost.
 * @param {string} appKey Application name or bundle ID.
 * @param {(app: HSApplication) => void} fn
 */
function onDeactivated(appKey, fn) {
  let lastApp = null;
  addHandler(appKey, {
    enable: () => {
      lastApp = hs.application.frontmost();
    },
    disable: () => {
      if (lastApp) {
        fn(lastApp);
        lastApp = null;
      }
    },
  });
}

/**
 * @param {AppHandler} handler
 * @param {"enable" | "disable"} method
 */
function callHandler(handler, method) {
  try {
    handler[method]();
  } catch (error) {
    console.error(`app-watch: ${method} handler: ${error?.stack || error}`);
  }
}

hs.application.on("didActivate", (app) => {
  // Disable first so hotkeys shared between apps hand over cleanly.
  for (const [appKey, list] of handlers) {
    if (!appMatches(app, appKey)) {
      list.forEach((handler) => callHandler(handler, "disable"));
    }
  }
  for (const [appKey, list] of handlers) {
    if (appMatches(app, appKey)) {
      list.forEach((handler) => callHandler(handler, "enable"));
    }
  }
});

hs.application.on("didDeactivate", (app) => {
  for (const [appKey, list] of handlers) {
    if (appMatches(app, appKey)) {
      list.forEach((handler) => callHandler(handler, "disable"));
    }
  }
});

/**
 * @typedef {Object} AppWatch
 * @property {typeof appBind} appBind
 * @property {typeof onActivated} onActivated
 * @property {typeof onDeactivated} onDeactivated
 * @property {typeof appMatches} appMatches
 */

/** @type {AppWatch} */
module.exports = { appBind, onActivated, onDeactivated, appMatches };
