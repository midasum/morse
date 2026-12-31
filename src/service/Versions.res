/** The app comes back on the screen. */
let returns: (unit => unit) => unit = %raw(`run =>
  globalThis.document?.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") run();
  })`)

/** Look for a new version of the app each time it comes back on the screen, and
 say when its files are on the device. A telephone keeps an app open for days, and
 the browser looks only when a page opens. */
let watches: (unit => unit) => unit = %raw(`run => {
  const workers = globalThis.navigator?.serviceWorker;
  if (!workers) return;
  // The first service worker of a device is no new version.
  let had = Boolean(workers.controller);
  workers.addEventListener("controllerchange", () => {
    if (had) run();
    had = true;
  });
  document.addEventListener("visibilitychange", async () => {
    if (document.visibilityState !== "visible") return;
    // With no network, there is nothing to look for.
    try {
      await (await workers.getRegistration())?.update();
    } catch {}
  });
}`)
