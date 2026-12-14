// Shift+Space leader mode: a modal that auto-exits after 1 second without a
// key press.

const TIMEOUT_SECONDS = 1;

const modal = hs.hotkey.createModal(["shift"], "space");

let locked = false;

// Only the most recently scheduled timeout may exit the modal; pressing a
// bound key invalidates the pending one.
let lastDeferTime = 0;

/** @param {number} seconds */
function deferExit(seconds) {
  const currentTime = hs.timer.absoluteTime();
  lastDeferTime = currentTime;
  hs.timer.doAfter(seconds, () => {
    if (lastDeferTime === currentTime) {
      modal.exit();
    }
  });
}

modal.onEnter = () => {
  if (locked) {
    // Lock mode shadows the leader key.
    modal.exit();
    hs.ui.alert("lock mode activated");
    return;
  }
  deferExit(TIMEOUT_SECONDS);
};

/** @type {Set<string>} */
const boundKeys = new Set();

/**
 * @param {string[]} mods
 * @param {string} key
 * @param {() => unknown} callback
 * @param {{repeatable?: boolean}} [opts]
 */
function bind(mods, key, callback, opts = {}) {
  const repeatable = opts.repeatable ?? false;
  const keyStr = [...mods, key].join("+");
  if (boundKeys.has(keyStr)) {
    throw new Error(`leader key '${keyStr}' is already bound`);
  }
  boundKeys.add(keyStr);

  modal.bind(mods, key, () => {
    lastDeferTime = 0;
    const onError = (error) =>
      console.error(`leader ${keyStr}: ${error?.stack || error}`);
    try {
      const result = callback();
      if (result instanceof Promise) {
        result.catch(onError);
      }
    } catch (error) {
      onError(error);
    }
    if (repeatable) {
      deferExit(TIMEOUT_SECONDS);
    } else {
      modal.exit();
    }
  });
}

function exit() {
  lastDeferTime = 0;
  modal.exit();
}

/** @param {boolean} value */
function setLocked(value) {
  locked = value;
  if (locked) {
    exit();
  }
}

/**
 * @typedef {Object} LeaderMode
 * @property {typeof bind} bind
 * @property {typeof exit} exit
 * @property {typeof setLocked} setLocked
 */

/** @type {LeaderMode} */
module.exports = { bind, exit, setLocked };
