let watcher = null;
let reloading = false;

function start() {
  if (watcher) {
    return watcher;
  }

  // Resolve symlinks so FSEvents watches the real directory
  // (~/.config/Hammerspoon2 is a Home Manager symlink to dotfiles/hammerspoon2).
  const watchDir =
    hs.fs.pathToAbsolute(hs.appinfo.configDir) || hs.appinfo.configDir;

  watcher = hs.fs.createPathWatcher(watchDir).setCallback((paths, _flags) => {
    if (reloading) {
      return;
    }
    const shouldReload = paths.some(
      (p) => p.endsWith(".js") || p.endsWith(".json"),
    );
    if (shouldReload) {
      reloading = true;
      console.log("Reloading Hammerspoon 2 config...");
      hs.reload();
    }
  });

  watcher.start();
  return watcher;
}

function stop() {
  if (watcher) {
    watcher.stop();
    watcher = null;
  }
}

/**
 * @typedef {Object} Reload
 * @property {typeof start} start
 * @property {typeof stop} stop
 */

/** @type {Reload} */
module.exports = { start, stop };
