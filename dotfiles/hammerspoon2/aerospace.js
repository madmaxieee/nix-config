// AeroSpace leader bindings and window queries.

const { shell } = require("./util");

/**
 * @param {string} args
 */
function aerospace(args) {
  return shell(`aerospace ${args}`);
}

/**
 * Run an aerospace command, logging (instead of throwing) on failure.
 * @param {string} args
 */
function run(args) {
  return aerospace(args).catch((error) => {
    console.error(
      `aerospace ${args}: ${error.message} (stderr=${JSON.stringify((error.stderr || "").trim())})`,
    );
  });
}

/** @param {"next" | "prev"} direction */
function cycleWorkspace(direction) {
  // skip workspace 0
  return run(
    `list-workspaces --all | grep -v '^0$' | aerospace workspace --wrap-around --stdin ${direction}`,
  );
}

/**
 * @param {typeof import("./leader-mode").bind} leaderBind
 */
function setup(leaderBind) {
  // aerospace debug query
  leaderBind(["shift"], "q", async () => {
    await run("list-windows --all --json >/tmp/aerospace-debug-query.json");
    hs.ui.alert("saved aerospace query result");
  });

  // toggle window floating
  leaderBind([], "f", () => run("layout floating tiling"));

  // zoom in/out a window (toggle accordion layout)
  leaderBind([], "z", () => run("layout tiles accordion"));

  leaderBind([], "r", () => run("workspace-back-and-forth"));

  leaderBind([], "l", () => cycleWorkspace("next"), { repeatable: true });
  leaderBind([], "h", () => cycleWorkspace("prev"), { repeatable: true });

  for (let i = 1; i <= 9; i++) {
    leaderBind([], String(i), () => run(`workspace ${i}`));
  }
  leaderBind([], "0", () => run("workspace 10"));
}

/**
 * Whether AeroSpace tiles the window (i.e. it isn't floating).
 * @param {number | string | null | undefined} winId
 * @returns {Promise<boolean>}
 */
async function isManaged(winId) {
  const targetId = Number(winId);
  if (winId == null || !Number.isFinite(targetId)) {
    return true;
  }

  let stdout;
  try {
    ({ stdout } = await aerospace(
      "list-windows --all --format '%{window-id} %{window-layout}'",
    ));
  } catch (error) {
    console.error(`aerospace isManaged: ${error.message}`);
    return false;
  }

  for (const line of stdout.split(/\r?\n/)) {
    const match = line.match(/^(\d+)\s+(\S+)$/);
    if (match && Number(match[1]) === targetId) {
      return match[2] !== "floating";
    }
  }
  return false;
}

/**
 * @typedef {Object} Aerospace
 * @property {typeof setup} setup
 * @property {typeof isManaged} isManaged
 */

/** @type {Aerospace} */
module.exports = { setup, isManaged };
