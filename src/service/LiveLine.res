// The socket to the gate. It opens again when it drops, and at once when the
// network or the person comes back.

type socket
@new external socket: string => socket = "WebSocket"
@send external send: (socket, string) => unit = "send"
@send external close: socket => unit = "close"
@set external onOpen: (socket, unit => unit) => unit = "onopen"
@set external onClose: (socket, unit => unit) => unit = "onclose"
@set external onMessage: (socket, {"data": string} => unit) => unit = "onmessage"
@scope("window") @val external listen: (string, unit => unit) => unit = "addEventListener"
@scope("document") @val external listenPage: (string, unit => unit) => unit = "addEventListener"
@scope("document") @val external visible: string = "visibilityState"

external news: JSON.t => Wire.news = "%identity"

let address: string = %raw(`location.origin.replace(/^http/, "ws") + import.meta.env.BASE_URL + "radif"`)

/** The gate sends a beat each 4 s. After this time with none, the line is dead,
 in ms: a telephone that changes its network does not say so. */
let dead = 10000.

let opens = (~me: string, ~clock: Clock.t): Line.opens =>
  (~receives, ~opened, ~dropped) => {
    let now = ref(None)
    let heard = ref(0.)
    let wait = ref(500)
    let retry = ref(() => ())

    let rec connects = () => {
      retry.contents()
      let one = socket(address)
      let open_ = ref(false)
      now := Some(one)
      heard := clock.now()
      one->onOpen(() => one->send(JSON.stringifyAny({"hello": me})->Option.getOr("")))
      one->onMessage(event => {
        heard := clock.now()
        if event["data"] == "beat" {
          if !open_.contents {
            open_ := true
            wait := 500
            opened(call => one->send(JSON.stringifyAny(call)->Option.getOr("")))
          }
        } else {
          receives(event["data"]->JSON.parseOrThrow->news)
        }
      })
      one->onClose(() => ends(one, open_))
    }
    and ends = (one, open_) =>
      if now.contents == Some(one) {
        now := None
        if open_.contents {
          open_ := false
          dropped()
        }
        retry := clock.after(wait.contents, connects)
        wait := Math.Int.min(wait.contents * 2, 8000)
      }

    let returns = () =>
      switch now.contents {
      | None => connects()
      | Some(one) if clock.now() -. heard.contents > dead => one->close
      | Some(_) => ()
      }
    listen("online", returns)
    listen("offline", () => now.contents->Option.forEach(close))
    listenPage("visibilitychange", () =>
      if visible == "visible" {
        returns()
      }
    )
    setInterval(returns, 5000)->ignore
    connects()
  }
