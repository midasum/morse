Theme.start()

/** The app opens with no network after its first visit. The worker starts after
 the files of that visit, so the page keeps them itself. */
let offline: unit => unit = %raw(`async () => {
  if (!navigator.serviceWorker) return;
  const base = new URL(import.meta.env.BASE_URL, location.href);
  try {
    await navigator.serviceWorker.register(base.pathname + "sw.js", { scope: base.pathname });
    await navigator.serviceWorker.ready;
    const files = performance
      .getEntriesByType("resource")
      .filter(({ name }) => name.startsWith(base.href) && !name.startsWith(base.href + "radif"))
      // Vite answers a style as a script, unless the request asks for a style.
      .map(({ name, initiatorType }) =>
        new Request(name, initiatorType === "link" && /\.css$/.test(name) ? { headers: { accept: "text/css,*/*;q=0.1" } } : {}),
      );
    const cache = await caches.open("morse");
    await Promise.allSettled([new Request(base.href), ...files].map(file => cache.add(file)));
  } catch (error) {
    console.error(error);
  }
}`)
offline()

ReactDOM.querySelector("#root")->Option.forEach(root =>
  ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<AppView />)
)
