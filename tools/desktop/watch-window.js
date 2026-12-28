
// Added to the browser window by the simulator test only: reports every few
// seconds whether the window counts as visible and how often its callbacks run.
{
  const started = Date.now();
  const counts = { frames: 0, idle: 0, engineIdle: 0, timer: 0 };
  const say = text =>
    dump(`WATCH ${((Date.now() - started) / 1000).toFixed(1)} ${text}\n`);

  for (const topic of [
    "browser-delayed-startup-finished",
    "sessionstore-windows-restored",
    "browser-startup-idle-tasks-finished",
    "browser-idle-startup-tasks-finished",
  ]) {
    Services.obs.addObserver(() => say(topic), topic);
  }

  const frame = () => (counts.frames++, requestAnimationFrame(frame));
  const idle = () => (counts.idle++, setTimeout(() => requestIdleCallback(idle), 50));
  const engineIdle = () => {
    counts.engineIdle++;
    setTimeout(() => ChromeUtils.idleDispatch(engineIdle), 50);
  };
  const tick = () => (counts.timer++, setTimeout(tick, 50));
  window.addEventListener("load", () => {
    say("window loaded");
    frame();
    requestIdleCallback(idle);
    ChromeUtils.idleDispatch(engineIdle);
    tick();
  }, { once: true });

  // Restoring the session waits for this file, first with decryption.
  const sessionFile = PathUtils.join(PathUtils.profileDir, "sessionstore.jsonlz4");
  const time = async (name, work) => {
    const from = Date.now();
    const result = await work().then(() => "read", error => error.name);
    say(`${name}: ${result} after ${Date.now() - from} ms`);
  };
  time("plain session file", () => IOUtils.readUTF8(sessionFile, { decompress: true }));
  time("decrypted session file", () =>
    IOUtils.readUTF8(sessionFile, { decompress: true, decrypt: "sessionstore" }));
  say("encryption available: " +
    Services.prefs.getBoolPref("browser.sessionstore.encryption.available", false));
  SessionStore.promiseInitialized.then(() => say("session store ready"));

  let left = 60;
  const timer = Cc["@mozilla.org/timer;1"].createInstance(Ci.nsITimer);
  timer.initWithCallback(() => {
    say(JSON.stringify({
      hidden: document.hidden,
      active: browsingContext.isActive,
      activeWindow: browsingContext.isActiveBrowserWindow,
      focus: document.hasFocus(),
      state: windowState,
      occluded: isFullyOccluded,
      size: [innerWidth, innerHeight],
      ...counts,
      page: globalThis.gBrowser?.selectedBrowser?.currentURI?.spec,
      busy: globalThis.gBrowser?.selectedBrowser?.webProgress?.isLoadingDocument,
    }));
    for (const key in counts) counts[key] = 0;
    if (!--left) timer.cancel();
  }, 5000, Ci.nsITimer.TYPE_REPEATING_SLACK);
}
