Theme.start()
Keyboard.start()

// The old service worker kept its files under this name. The new one has the same
// address, so the browser replaces it, but nothing deletes the files.
%%raw(`globalThis.caches?.delete("morse").catch(() => {})`)

ReactDOM.querySelector("#root")->Option.forEach(root =>
  ReactDOM.Client.createRoot(root)->ReactDOM.Client.Root.render(<AppView />)
)
