// The storage of the browser failed: a write is lost at the next start. The store
// can live in the worker, so the news goes to each page over a channel.

type channel
@new external channel: string => channel = "BroadcastChannel"
@send external posts: (channel, string) => unit = "postMessage"
@send external closes: channel => unit = "close"
@set external onMessage: (channel, unit => unit) => unit = "onmessage"

let name = "morse unkept"

/** From the store: a write was not kept. */
let says = () => {
  let channel = channel(name)
  channel->posts("unkept")
  channel->closes
}

/** For a page. The answer stops it. */
let hears = run => {
  let channel = channel(name)
  channel->onMessage(run)
  () => channel->closes
}
