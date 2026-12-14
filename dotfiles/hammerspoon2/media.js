// Media controls on behalf of SketchyBar's media widget, e.g.
// `echo 'MediaPlayPause("com.spotify.client")' | hs2 --no-prompt`.
// Every function takes the bundle ID of the app currently playing media
// (or nothing, to fall back to the generic media keys).

const SPOTIFY = "com.spotify.client";
const PODCASTS = "com.apple.podcasts";

/**
 * @param {string} command
 */
function spotify(command) {
  hs.osascript.applescript(`tell application "Spotify" to ${command}`);
}

/**
 * Send a keystroke straight to Podcasts, without activating it.
 * @param {string[]} mods
 * @param {string} key
 */
function podcastsKeyStroke(mods, key) {
  const app = hs.application.matchingBundleID(PODCASTS);
  if (!app) {
    return;
  }
  hs.eventtap.keyStroke(mods, key, app);
}

/**
 * @param {string} [bundleID]
 */
function playPause(bundleID) {
  if (bundleID === SPOTIFY) {
    spotify("playpause");
  } else if (bundleID === PODCASTS) {
    podcastsKeyStroke([], "space");
  } else {
    hs.eventtap.systemKeyStroke("PLAY");
  }
}

/**
 * @param {string} [bundleID]
 */
function nextTrack(bundleID) {
  if (bundleID === SPOTIFY) {
    spotify("next track");
  } else if (bundleID === PODCASTS) {
    podcastsKeyStroke(["cmd"], "right");
  } else {
    hs.eventtap.systemKeyStroke("NEXT");
  }
}

/**
 * @param {string} [bundleID]
 */
function previousTrack(bundleID) {
  if (bundleID === SPOTIFY) {
    spotify("previous track");
  } else if (bundleID === PODCASTS) {
    podcastsKeyStroke(["cmd"], "left");
  } else {
    hs.eventtap.systemKeyStroke("PREVIOUS");
  }
}

/**
 * Close the app's main window if it's frontmost, otherwise launch/focus it.
 * @param {string} bundleID
 */
function toggleApp(bundleID) {
  if (!bundleID) {
    return;
  }
  const app = hs.application.matchingBundleID(bundleID);
  const win = app?.mainWindow;
  if (app?.isActive && win) {
    win.close();
  } else {
    hs.application.launchOrFocus(bundleID);
  }
}

/**
 * @typedef {Object} Media
 * @property {typeof playPause} playPause
 * @property {typeof nextTrack} nextTrack
 * @property {typeof previousTrack} previousTrack
 * @property {typeof toggleApp} toggleApp
 */

/** @type {Media} */
module.exports = { playPause, nextTrack, previousTrack, toggleApp };
