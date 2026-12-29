// The dialogs, the groups, and the live message.

open Ui

let path = id => `chat/${encodeURIComponent(id)}`

/** Nothing is lost with no network: the person must know that it waits. */
module Network = {
  @react.component
  let make = TiliaReact.leaf((~rows: Store.t) =>
    switch Live.radif.state.value {
    | SessionEnded(_) =>
      <button onClick={_ => go("sign-in")} className="h-14 shrink-0 text-center text-lg underline">
        {React.string("Sign in again: your messages wait")}
      </button>
    | _ if rows.online => React.null
    | _ =>
      <p role="status" className="shrink-0 py-2 text-center text-muted">
        {React.string("No network: your messages wait")}
      </p>
    }
  )
}

module List = {
  @react.component
  let make = TiliaReact.leaf((~session: Live.session) => {
    let {chat, rows} = session
    <>
      <header className="flex h-20 shrink-0 items-center justify-between px-5">
        <h1 className="font-title text-2xl font-semibold"> {React.string("Chat")} </h1>
        <Pill label="Settings" onClick={() => go("settings")}>
          {React.string(rows.name(rows.me)->Option.getOr("Settings"))}
        </Pill>
      </header>
      <Network rows />
      <main className="relative flex min-h-0 flex-1 flex-col overflow-y-auto px-4 pb-28">
        {chat.talks == []
          ? <p className="m-auto text-center text-xl text-muted">
              {React.string("Press + to start a dialog")}
            </p>
          : React.null}
        {chat.talks
        ->Array.map(talk =>
          <button
            key=talk.id
            onClick={_ => go(path(talk.id))}
            className="flex h-20 shrink-0 items-center gap-5 border-b border-faint px-2 text-left"
          >
            <span
              className={"min-w-0 flex-1 truncate text-2xl " ++ (
                talk.unread ? "font-semibold" : ""
              )}
            >
              {React.string(talk.title)}
            </span>
            {talk.unread
              ? <span ariaLabel="new" className="size-3 shrink-0 rounded-full bg-sign" />
              : React.null}
          </button>
        )
        ->React.array}
      </main>
      <div className="relative">
        <button
          ariaLabel="New dialog"
          onClick={_ => go("new")}
          className="glow absolute right-5 bottom-5 flex size-18 items-center justify-center rounded-full bg-act text-4xl text-on-act"
        >
          {React.string("+")}
        </button>
      </div>
      <Tabs on="chat" />
    </>
  })
}

/** Make a link for one person: they open it, and the two can start a dialog. */
module Invites = {
  type sent = Not | Copied | Shows(string) | Refused(string)

  // The telephone shows its own list: messages, mail and others.
  let sends: string => promise<bool> = %raw(`async link => {
    if (navigator.share) {
      await navigator.share({ url: link }).catch(error => {
        if (error.name !== "AbortError") throw error;
      });
      return false;
    }
    await navigator.clipboard.writeText(link);
    return true;
  }`)

  // A link has a secret, and works for one person: each touch makes a new one.
  let invites = async says =>
    switch await Live.radif.invite() {
    | Error(refusal) => says(_ => Refused(WhoView.says(refusal)))
    | Ok({link}) =>
      let link = Live.address(link)
      switch await sends(link) {
      | copied => says(_ => copied ? Copied : Not)
      // The browser can refuse after the wait for the link.
      | exception _ => says(_ => Shows(link))
      }
    }

  @react.component
  let make = () => {
    let (sent, says) = React.useState(() => Not)
    <>
      {switch sent {
      | Shows(text) | Refused(text) =>
        <p className="px-2 text-center break-all text-muted select-text"> {React.string(text)} </p>
      | Not | Copied => React.null
      }}
      <button
        type_="button"
        onClick={_ => invites(says)->ignore}
        className="h-16 shrink-0 rounded-btn border-2 border-sign px-6 font-title text-xl font-semibold"
      >
        {React.string(sent == Copied ? "The link is copied" : "Invite a friend")}
      </button>
    </>
  }
}

/** The screen that a link opens. The two persons are then in the book of each
 other, and can start a dialog. */
module With = {
  type shown = Asks | Shows(string) | Fails(string)

  @react.component
  let make = (~chat: Chat.t, ~link) => {
    let (shown, shows) = React.useState(() => Asks)
    React.useEffect0(() => {
      let asks = async () =>
        switch await Live.radif.invitation(link) {
        | Ok({title, email}) =>
          shows(_ => Shows(title->Option.orElse(email)->Option.getOr("A friend")))
        | Error(refusal) => shows(_ => Fails(WhoView.says(refusal)))
        }
      asks()->ignore
      None
    })
    let joins = async () =>
      switch await Live.radif.join(link) {
      | Ok({inviter}) =>
        switch chat.starts([Records.id(inviter)], "") {
        | Some(id) => replace(path(id))
        | None => replace("chat")
        }
      | Error(refusal) => shows(_ => Fails(WhoView.says(refusal)))
      }
    <main className="flex flex-1 flex-col justify-end gap-8 px-4 pb-8">
      {switch shown {
      | Asks => React.null
      | Shows(name) =>
        <>
          <h1 className="text-center font-title text-4xl font-semibold"> {React.string(name)} </h1>
          <Wide onClick={() => joins()->ignore}> {React.string("Start the dialog")} </Wide>
        </>
      | Fails(problem) =>
        <>
          <p className="text-center text-xl text-muted"> {React.string(problem)} </p>
          <Wide onClick={() => replace("chat")}> {React.string("Chat")} </Wide>
        </>
      }}
    </main>
  }
}

/** Choose persons: a new dialog, a new group, or more persons for a group. */
module Persons = {
  @react.component
  let make = TiliaReact.leaf((~chat: Chat.t, ~group: option<Chat.talk>=?) => {
    let (chosen, chooses) = React.useState(() => [])
    let (title, types) = React.useState(() => "")
    let there = group->Option.mapOr([], group => group.members->Array.map(member => member.id))
    let people = chat.people->Array.filter(person => !(there->Array.includes(person.id)))
    let title = title->String.trim
    let names =
      people->Array.filter(person => chosen->Array.includes(person.id))->Array.map(one => one.name)
    let makes = group == None && (title != "" || chosen->Array.length > 1)
    <>
      <header className="mx-3 flex h-20 shrink-0 items-center gap-1.5 border-b border-soft">
        <Back onClick=back />
        <h1 className="truncate font-title text-xl font-semibold">
          {React.string(group->Option.mapOr("With whom?", group => `Who joins ${group.title}?`))}
        </h1>
      </header>
      <main className="flex min-h-0 flex-1 flex-col gap-2 overflow-y-auto px-4 py-4 before:mt-auto">
        {people == []
          ? <p className="m-auto text-center text-xl text-muted">
              {React.string("Send your link to a friend. The dialog starts when they open it.")}
            </p>
          : React.null}
        {people
        ->Array.map(({id, name}) => {
          let on = chosen->Array.includes(id)
          <button
            key=id
            ariaPressed={on ? #"true" : #"false"}
            onClick={_ =>
              chooses(
                chosen => on ? chosen->Array.filter(one => one != id) : Array.concat(chosen, [id]),
              )}
            className={"flex min-h-16 shrink-0 items-center gap-4 rounded-box border-2 px-5 text-left text-2xl " ++ (
              on ? "border-sign bg-card" : "border-faint"
            )}
          >
            <span className={"size-5 rounded-full " ++ (on ? "bg-live" : "bg-faint")} />
            {React.string(name)}
          </button>
        })
        ->React.array}
      </main>
      {chosen == []
        ? <div className="flex shrink-0 flex-col gap-3 px-4 pb-8">
            <Invites />
          </div>
        : <div className="flex shrink-0 flex-col gap-3 px-4 pb-8">
            {group == None
              ? <input
                  ariaLabel="The name of the group"
                  placeholder="A name makes a group"
                  maxLength=40
                  autoComplete="off"
                  className="h-16 rounded-btn border-2 border-soft bg-card px-6 text-2xl outline-none select-text"
                  onChange={event => {
                    let value: string = (event->ReactEvent.Form.target)["value"]
                    types(_ => value)
                  }}
                />
              : React.null}
            <Wide
              onClick={() =>
                switch group {
                | Some(group) =>
                  chat.adds(group.id, chosen)
                  back()
                | None =>
                  let names = names->Array.join(", ")->String.slice(~start=0, ~end=40)
                  let id = chat.starts(chosen, !makes ? "" : title == "" ? names : title)
                  id->Option.forEach(id => replace(path(id)))
                }}
            >
              {React.string(group != None ? "Add" : makes ? "Make the group" : "Start the dialog")}
            </Wide>
          </div>}
    </>
  })
}

/** The image of a drawing: the preview of a pen file, or an image sent before
 the pen files. A device opens each one once. */
module Picture = {
  @val @scope("URL") external url: Store.image => string = "createObjectURL"
  /** `image` is what the person exports: the preview of a pen file, or the
   image sent before the pen files. `pen` is the file; `url` shows an image. */
  type opened = {image: Store.image, pen: option<Pen.File.bytes>, url: string}
  let opened: Map.t<string, opened> = Map.make()

  /** The type of a pen file, for the store. */
  let penType = "application/x-epure-pen"
  let blobOf: (Pen.File.bytes, string) => Store.image = %raw(`(bytes, type) => new Blob([bytes], { type })`)
  let bytesOf: Store.image => promise<Pen.File.bytes> = %raw(`async blob => new Uint8Array(await blob.arrayBuffer())`)

  let read = async file => {
    let bytes = await bytesOf(file)
    switch Drawing.kindOf(bytes) {
    | Pen(preview) => {
        image: blobOf(preview.data, Pen.File.mimeOf(preview.image)),
        pen: Some(bytes),
        url: "",
      }
    | Image => {image: file, pen: None, url: url(file)}
    }
  }

  let use = (~chat: Chat.t, drawing) => {
    let key = JSON.stringify(drawing)
    let (shown, shows) = React.useState(() => opened->Map.get(key))
    React.useEffect1(() => {
      if shown == None {
        let opens = async () =>
          switch await chat.sees(drawing) {
          | Some(file) =>
            let one = await read(file)
            opened->Map.set(key, one)
            shows(_ => Some(one))
          | None => ()
          }
        opens()->ignore
      }
      None
    }, [key])
    shown
  }

  /** The telephone shows its own list: messages, photos and others. A browser
   with no list downloads the image. */
  let exports: Store.image => promise<unit> = %raw(`async image => {
    const type = image.type || "image/png";
    const name = "drawing." + (type.split("/")[1] === "jpeg" ? "jpg" : type.split("/")[1]);
    const file = new File([image], name, { type });
    if (navigator.canShare?.({ files: [file] })) {
      // A browser can refuse after a wait for the image: then it downloads.
      const shared = await navigator.share({ files: [file] }).then(
        () => true,
        error => error.name === "AbortError",
      );
      if (shared) return;
    }
    const link = document.createElement("a");
    link.href = URL.createObjectURL(file);
    link.download = name;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 1000);
  }`)

  @react.component
  let make = (~chat, ~drawing, ~className) =>
    switch use(~chat, drawing) {
    | Some({pen: Some(bytes)}) => <Pen.Preview bytes alt="A drawing" className />
    | Some({url}) => <img src=url alt="A drawing" className draggable=false />
    | None => <span className={className ++ " block"} />
    }
}

/** The fingers, the mouse and the wheel on an element: `moves` gets the places
 before and after, in the window. As the chat of epure. */
let follows: (
  Dom.element,
  (array<Pen.Gesture.spot>, array<Pen.Gesture.spot>) => unit,
) => unit => unit = %raw(`(element, moves) => {
  const held = new Map()
  const down = event => {
    event.preventDefault()
    if (held.size === 2) return
    element.setPointerCapture(event.pointerId)
    held.set(event.pointerId, {x: event.clientX, y: event.clientY})
  }
  const move = event => {
    if (!held.has(event.pointerId)) return
    const before = [...held.values()]
    held.set(event.pointerId, {x: event.clientX, y: event.clientY})
    moves(before, [...held.values()])
  }
  const up = event => held.delete(event.pointerId)
  const wheel = event => {
    event.preventDefault()
    const {clientX: x, clientY: y} = event
    if (event.ctrlKey || event.metaKey) {
      const by = Math.exp(-event.deltaY / 200)
      moves([{x: x - 100, y}, {x: x + 100, y}], [{x: x - 100 * by, y}, {x: x + 100 * by, y}])
    } else moves([{x, y}], [{x: x - event.deltaX, y: y - event.deltaY}])
  }
  const all = {pointerdown: down, pointermove: move, pointerup: up, pointercancel: up, wheel}
  for (const name in all) element.addEventListener(name, all[name], {passive: false})
  return () => { for (const name in all) element.removeEventListener(name, all[name]) }
}`)

let windowSize: unit => Drawing.size = %raw(`() => ({ width: window.innerWidth, height: window.innerHeight })`)
/** Each change of the size of the window, as a turn of the telephone. */
let resizes: (unit => unit) => unit => unit = %raw(`then => {
  window.addEventListener("resize", then)
  return () => window.removeEventListener("resize", then)
}`)

/** The drawing itself on the full screen: no edge, with pan and zoom. A sheet
 over the pad takes the fingers, so nothing draws on it. */
module Viewer = {
  @react.component
  let make = (~drawing: Drawing.t, ~image, ~onClose) => {
    let (pad, _) = React.useState(() => Drawing.shows(drawing, ~window=windowSize()))
    let sheet = React.useRef(Nullable.null)
    React.useEffect1(() =>
      sheet.current
      ->Nullable.toOption
      ->Option.map(element =>
        follows(element, (before, after) => pad.view = Drawing.moved(pad.view, before, after))
      )
    , [pad])
    React.useEffect1(() => {
      let last = ref(windowSize())
      Some(
        resizes(() => {
          let now = windowSize()
          drawing.frame->Option.forEach(frame =>
            pad.view = Drawing.turns(pad.view, frame, ~before=last.contents, ~after=now)
          )
          last := now
        }),
      )
    }, [pad])
    <section ariaLabel="The drawing" className="fixed inset-0 z-20 bg-gap">
      <Pen.ScribbleView pad tray=React.null theme={Pen.Color.isDark(pad.page.desk) ? "dark" : "light"} />
      <div className="absolute inset-0 z-50 touch-none" ref={ReactDOM.Ref.domRef(sheet)} />
      <header
        className="absolute inset-x-0 top-0 z-[51] mx-3 flex h-20 items-center justify-between pt-[env(safe-area-inset-top)]"
      >
        <Back
          onClick={() => {
            // The view reads the paint back from the GPU at its end: with no
            // tile, it has nothing to read.
            Pen.Wet.clears(pad.paper)
            onClose()
          }}
        />
        <Icon
          label="Export"
          d="M12 15V3M7 8l5-5 5 5M5 13v6a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-6"
          onClick={() => Picture.exports(image)->ignore}
        />
      </header>
    </section>
  }
}

/** A drawing, large, over the dialog. Nobody can change it: it can only go
 elsewhere. A pen file opens on the full screen; an image sent before shows as
 it was. */
module Large = {
  @react.component
  let make = (~chat: Chat.t, ~drawing, ~onClose) => {
    let shown = Picture.use(~chat, drawing)
    let (opened, opens) = React.useState(() => None)
    React.useEffect1(() => {
      switch shown {
      | Some({pen: Some(bytes)}) if opened == None =>
        let reads = async () => {
          let one = await Drawing.opens(bytes)
          opens(_ => Some(one))
        }
        reads()->ignore
      | _ => ()
      }
      None
    }, [shown])
    switch (shown, opened) {
    | (Some({image}), Some(drawing)) => <Viewer drawing image onClose />
    | _ =>
      <section
        ariaLabel="The drawing"
        className="fixed inset-0 z-20 flex flex-col bg-card"
        style={{background: "var(--page)"}}
      >
        <header className="mx-3 flex h-20 shrink-0 items-center">
          <Back onClick=onClose />
        </header>
        <main className="flex min-h-0 flex-1 items-center justify-center px-4">
          {switch shown {
          | Some({url, pen: None}) =>
            <img
              src=url
              alt="A drawing"
              draggable=false
              className="max-h-full max-w-full object-contain"
            />
          | _ => <p className="text-xl text-muted"> {React.string("The drawing comes")} </p>
          }}
        </main>
        <div className="shrink-0 px-4 pt-4 pb-8">
          <Wide onClick={() => shown->Option.forEach(({image}) => Picture.exports(image)->ignore)}>
            {React.string("Export")}
          </Wide>
        </div>
      </section>
    }
  }
}

/** A message: a circle, or its signs. A touch plays it. */
module Bubble = {
  @react.component
  let make = (
    ~chat: Chat.t,
    ~message: Chat.message,
    ~group,
    ~code,
    ~live=false,
    ~playing=false,
    ~onClick=() => (),
  ) => {
    let {mine, waits, unheard} = message
    let who = group && !mine ? message.name->String.slice(~start=0, ~end=1)->String.toUpperCase : ""
    <div className={"flex items-center gap-3 " ++ (mine ? "justify-end" : "")}>
      {switch message.drawing {
      | Some(drawing) =>
        <button
          ariaLabel={waits
            ? "Open the drawing. It waits for the network"
            : unheard
            ? "Open the new drawing"
            : "Open the drawing"}
          dataTestId="circle"
          onClick={_ => onClick()}
          className={"flex items-start gap-3 " ++ (waits ? "opacity-50" : "")}
        >
          {who == ""
            ? React.null
            : <span className="w-4 text-lg text-muted"> {React.string(who)} </span>}
          <Picture
            chat
            drawing
            className="h-36 w-44 object-contain"
          />
        </button>
      | None =>
        <button
          ariaLabel={live
            ? "The message now"
            : waits
            ? "Listen to the message. It waits for the network"
            : unheard
            ? "Listen to the new message"
            : "Listen to the message"}
          dataTestId="circle"
          onClick={_ => onClick()}
          className={code
            ? "flex min-h-12 max-w-[85%] items-center gap-4 " ++ (waits ? "opacity-50" : "")
            : "flex size-14 items-center justify-center rounded-full border-3 text-xl " ++
              (live
                ? "border-live text-live"
                : waits
                ? "border-dashed border-sign"
                : mine
                ? "border-sign bg-sign"
                : "border-sign") ++ (playing ? " plays" : "")}
        >
          {code
            ? <>
                {who == ""
                  ? React.null
                  : <span className="w-4 text-lg text-muted"> {React.string(who)} </span>}
                <Code
                  words={Hand.signs(Hand.start, message.marks)}
                  unit=7
                  color={live || playing ? "bg-live" : "bg-sign"}
                  right=mine
                />
              </>
            : who != ""
            ? React.string(who)
            : live
            ? <span className="size-5 rounded-full bg-live" />
            : React.null}
        </button>
      }}
      // It goes away when the person listens.
      {unheard ? <span className="size-3 shrink-0 rounded-full bg-live" /> : React.null}
    </div>
  }
}

/** Where the finger draws: the surface of `@epure/pen`. One finger draws, two
 move and zoom. Its tray, at the bottom, has undo. */
module Surface = {
  /** A color of the current theme, as "#rrggbbff". `--page` is a gradient in two
   themes, so the paper takes `--gap`, the plain color of the page in each theme. */
  let token: string => string = %raw(`name =>
    getComputedStyle(document.documentElement).getPropertyValue(name).trim() + "ff"`)

  let make = () => {
    let paper = token("--gap")
    let pad = Pen.Pad.make(
      ~settings=Paper.settings(~kept=Live.shelf.reads(Paper.key), ~ink=token("--ink")),
      ~onSettings=settings => Live.shelf.keeps(Paper.key, JSON.stringify(settings)),
      ~finger=true,
      ~mobile=true,
      ~page={...Pen.Pages.defaults, desk: paper},
      ~zoom=Paper.zooms,
      ~tiles=Paper.tiles,
    )
    // A telephone has no room for the board: the pen opens it at each start.
    pad.boardShut = true
    pad
  }

  /** The theme of the pad follows its paper. */
  let theme = (pad: Pen.Pad.t) => Pen.Color.isDark(pad.page.desk) ? "dark" : "light"

  let ratio: unit => float = %raw(`() => window.devicePixelRatio || 1`)
  let png: string => Store.image = %raw(`text => {
    const bytes = Uint8Array.from(atob(text), letter => letter.charCodeAt(0));
    return new Blob([bytes], { type: "image/png" });
  }`)

  /** After each touch: with a drawing, a swipe to go back keeps the page.
   Safari gives the tilt only from a tap. */
  let touched = pad => {
    Pen.Browser.holdsBack(~keeps=() => !Pen.Check.isEmpty(pad))
    if pad.settings.gravity {
      Pen.Browser.asksTilt()
    }
  }

  /** The preview: a WebP with a clear ground, so the drawing lies on the
   background of the dialog, a gradient too. */
  let look = {...Pen.Saving.usual, format: Webp({quality: 0.8, alpha: true})}

  /** The paint of the brush goes into the wet paper: the region needs it. The
   save takes it by itself. */
  let flattens = (pad: Pen.Pad.t) => Promise.make((done, _) => pad.flattens(() => done()))

  /** The image of the drawing, or None when nothing is drawn. */
  let ends = pad =>
    Promise.make((done, _) =>
      Pen.Check.ends(pad, ~ratio=ratio(), ~onDone=given => done(given->Option.map(png)))->ignore
    )
}

/** The pen, in the top right corner of the key: away from the thumb. A touch
 there is never a mark. */
module Draws = {
  @react.component
  let make = (~onClick) =>
    <button
      ariaLabel="Draw"
      onPointerDown={event => ReactEvent.Pointer.stopPropagation(event)}
      onClick={_ => onClick()}
      className="absolute top-2 right-2 flex size-14 items-center justify-center rounded-full border-2 border-soft bg-card"
    >
      <svg
        viewBox="0 0 24 24"
        className="size-7"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <path d="M4 20l1.5-5L16 4.5l3.5 3.5L9 18.5zM14 6.5l3.5 3.5" />
      </svg>
    </button>
}

/** The sheet covers the whole screen, in the color of the page. */
module Sheet = {
  module Round = {
    @react.component
    let make = (~label, ~onClick, ~main=false, ~d) =>
      <button
        ariaLabel=label
        onClick={_ => onClick()}
        className={"flex size-14 shrink-0 items-center justify-center rounded-full " ++ (
          main ? "bg-act text-on-act" : "border-2 border-soft"
        )}
      >
        <svg
          viewBox="0 0 24 24"
          className="size-7"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d />
        </svg>
      </button>
  }

  /** The buttons of the sheet. They hide while the person sets the region of
   the preview, where the tray is the bar: the pad keeps its size. */
  module Bar = {
    @react.component
    let make = TiliaReact.leaf((~pad: Pen.Pad.t, ~children) =>
      <div
        className={"flex shrink-0 items-center justify-between px-3 py-2 " ++ (
          pad.region == None ? "" : "invisible"
        )}
      >
        children
      </div>
    )
  }

  @react.component
  let make = (~chat: Chat.t, ~place, ~onClose) => {
    let (pad, _) = React.useState(Surface.make)
    let (sending, sends) = React.useState(() => false)
    let closes = () => {
      // A swipe back no longer keeps the page.
      Pen.Browser.freesBack()
      onClose()
    }
    let send = async () =>
      if !sending {
        sends(_ => true)
        switch await Drawing.sends({
          empty: () => Pen.Check.isEmpty(pad),
          region: async () => {
            await Surface.flattens(pad)
            await Pen.Saving.region(pad, ~look=Surface.look)
          },
          pens: frame => Pen.Saving.encode(pad, ~look=Some({...Surface.look, frame})),
          draws: bytes => chat.draws(place, Picture.blobOf(bytes, Picture.penType)),
        }) {
        | Sent => closes()
        | Blank | Back | Kept => sends(_ => false)
        }
      }
    <section
      ariaLabel="The sheet"
      className="fixed inset-0 z-40 flex flex-col bg-gap pt-[env(safe-area-inset-top)] pb-[env(safe-area-inset-bottom)]"
    >
      <Bar pad>
        <Round label="Close" onClick=closes d="M6 6l12 12M18 6L6 18" />
        <Round label="Send" main=true onClick={() => send()->ignore} d="M4 12h15M13 6l6 6-6 6" />
      </Bar>
      <div className="relative min-h-0 flex-1 overflow-hidden" onPointerUp={_ => Surface.touched(pad)}>
        <Pen.ScribbleView pad theme={Surface.theme(pad)} />
      </div>
    </section>
  }
}

/** The surface alone, with no sign-in: a person tries it, and exports the
 image. Nothing goes to radif. */
module Draw = {
  @react.component
  let make = () => {
    let (pad, _) = React.useState(Surface.make)
    let exports = async () =>
      switch await Surface.ends(pad) {
      | Some(image) => await Picture.exports(image)
      | None => ()
      }
    <>
      <header className="mx-3 flex h-20 shrink-0 items-center justify-between">
        <Back
          onClick={() => {
            Pen.Browser.freesBack()
            go("")
          }}
        />
        <h1 className="font-title text-xl font-semibold"> {React.string("Draw")} </h1>
        <Sheet.Round
          label="Export"
          main=true
          onClick={() => exports()->ignore}
          d="M12 15V3M7 8l5-5 5 5M5 13v6a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-6"
        />
      </header>
      <main
        className="relative mx-3 mb-3 min-h-0 flex-1 overflow-hidden rounded-box border-2 border-soft"
        onPointerUp={_ => Surface.touched(pad)}
      >
        <Pen.ScribbleView pad theme={Surface.theme(pad)} />
      </main>
    </>
  }
}

/** The key of a dialog: each mark goes live, then the message goes. */
let useSays = (~chat: Chat.t, ~place, ~guide="", ~ended=() => ()) => {
  let id = React.useRef(None)
  let now = () =>
    switch id.current {
    | Some(id) => id
    | None =>
      let fresh = chat.mints(place)
      id.current = Some(fresh)
      fresh
    }
  Live.useKeying(
    ~guide,
    ~onMarks=marks => chat.signals(place, now(), marks),
    ~onMessage=message => {
      chat.says(place, now(), message.marks)
      id.current = None
      ended()
    },
  )
}

/** A text to follow, with its signs. Its last letter ends the message. */
module Follows = {
  @react.component
  let make = TiliaReact.leaf((~chat, ~place, ~text, ~ended) => {
    let keying = useSays(~chat, ~place, ~guide=text, ~ended)
    <Touch keying className="key flex min-h-0 flex-1 flex-col">
      <main className="flex min-h-0 flex-1 items-center justify-center">
        <Guide text done=keying.done signs=keying.signs wrong=?keying.wrong />
      </main>
      <Zone on=keying.pressed />
    </Touch>
  })
}

/** The controls of the message that plays, in the place of the key. */
module Controls = {
  let time = ms => {
    let seconds = ms / 1000
    `${(seconds / 60)->Int.toString}:${mod(seconds, 60)->Int.toString->String.padStart(2, "0")}`
  }

  module Slider = {
    @react.component
    let make = (~label, ~value, ~max, ~step, ~says, ~onMove) =>
      <input
        type_="range"
        className="slider min-w-0 flex-1"
        ariaLabel=label
        ariaValuetext=says
        min="0"
        max={max->Float.toString}
        step
        value={value->Float.toString}
        style={ReactDOM.Style.unsafeAddProp(
          {},
          "--part",
          `${(max == 0. ? 0. : 100. *. value /. max)->Float.toString}%`,
        )}
        onChange={event => {
          let value: string = (event->ReactEvent.Form.target)["value"]
          value->Float.fromString->Option.forEach(onMove)
        }}
      />
  }

  module Round = {
    @react.component
    let make = (~label, ~onClick, ~large=false, ~children) =>
      <button
        ariaLabel=label
        onClick={_ => onClick()}
        className={"flex shrink-0 items-center justify-center rounded-full " ++ (
          large ? "size-20 bg-act text-on-act" : "size-16 border-2 border-soft"
        )}
      >
        <svg
          viewBox="0 0 24 24"
          className={large ? "size-10" : "size-9"}
          fill="none"
          stroke="currentColor"
          strokeWidth="1.8"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          children
        </svg>
      </button>
  }

  let ten =
    <text
      x="12"
      y="16"
      textAnchor="middle"
      fontSize="7.5"
      fontWeight="600"
      fill="currentColor"
      stroke="none"
    >
      {React.string("10")}
    </text>

  @react.component
  let make = TiliaReact.leaf((~player: Player.t) =>
    <section
      ariaLabel="The message that plays"
      dataTestId="player"
      className="mx-3 mb-3 flex min-h-0 flex-1 flex-col justify-evenly overflow-hidden rounded-box border-2 border-soft bg-card px-5"
    >
      <div className="flex items-center gap-3">
        <span className="w-11 tabular-nums text-muted"> {React.string(time(player.at))} </span>
        <Slider
          label="The place in the message"
          value={player.at->Int.toFloat}
          max={player.length->Int.toFloat}
          step=10.
          says={`${time(player.at)} of ${time(player.length)}`}
          onMove={at => player.goes(at->Float.toInt)}
        />
        <span className="w-11 text-right tabular-nums text-muted">
          {React.string(time(player.length))}
        </span>
      </div>
      <div className="flex items-center justify-between">
        <Round label="10 seconds back" onClick={() => player.jumps(-10000)}>
          <path d="M5.5 6.5a9 9 0 1 1-2.3 4M5.5 2.5v4h4" />
          ten
        </Round>
        <Round large=true label={player.paused ? "Play" : "Pause"} onClick=player.pauses>
          {player.paused
            ? <path d="M8 5v14l11-7z" fill="currentColor" />
            : <path d="M8.5 5.5v13M15.5 5.5v13" strokeWidth="3.5" />}
        </Round>
        <Round label="10 seconds forward" onClick={() => player.jumps(10000)}>
          <path d="M18.5 6.5a9 9 0 1 0 2.3 4M18.5 2.5v4h-4" />
          ten
        </Round>
        <Round label="Stop" onClick=player.stops>
          <path d="M7 7h10v10H7z" fill="currentColor" />
        </Round>
      </div>
      <div className="flex items-center gap-3">
        <svg
          viewBox="0 0 24 24"
          className="size-7 shrink-0 text-muted"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M3 9.5h3.5L11 6v12l-4.5-3.5H3zM15 9a4.5 4.5 0 0 1 0 6M18 6.5a8 8 0 0 1 0 11" />
        </svg>
        <Slider
          label="The volume"
          value=player.volume
          max=1.
          step=0.05
          says={`${(100. *. player.volume)->Float.toFixed(~digits=0)} %`}
          onMove=player.sets
        />
      </div>
    </section>
  )

  /** A touch out of the player stops the message, and does nothing else. A drag
   is not a touch: the messages still scroll. */
  let stopsOutside: (unit => unit) => unit => unit = %raw(`stops => {
    const touches = event => {
      if (event.target.closest("[data-testid=player]")) return;
      event.preventDefault();
      event.stopPropagation();
      stops();
    };
    document.addEventListener("click", touches, true);
    return () => document.removeEventListener("click", touches, true);
  }`)
}

module Talk = {
  @react.component
  let make = TiliaReact.leaf((~chat: Chat.t, ~talk: Chat.talk, ~code, ~writes, ~children) => {
    let player = Live.player
    let playing = player.id
    let keying = useSays(~chat, ~place=talk.id)
    let (drawing, draws) = React.useState(() => false)
    let (large, enlarges) = React.useState(() => None)
    React.useEffect0(() => Some(player.stops))
    React.useEffect1(
      () => playing == None ? None : Some(Controls.stopsOutside(player.stops)),
      [playing == None],
    )
    // During a message, a sound would disturb the hand.
    // A drawing does not play: it opens large.
    let plays = (message: Chat.message) =>
      if !keying.open_ {
        chat.listens(talk.id, message.id)
        switch message.drawing {
        | Some(drawing) => enlarges(_ => Some(drawing))
        | None => player.plays(message.id, message.marks)
        }
      }
    let {group} = talk
    let list =
      <main className="flex min-h-0 flex-1 touch-pan-y flex-col-reverse overflow-y-auto px-5 py-4">
        // Reversed around the list, so that it opens on the last message.
        <div className="flex flex-col gap-4">
          {talk.messages
          ->Array.map(message =>
            <Bubble
              key=message.id
              chat
              message
              group
              code
              playing={playing == Some(message.id)}
              onClick={() => plays(message)}
            />
          )
          ->React.array}
          {talk.lives
          ->Array.map(message => <Bubble key=message.id chat message group code live=true />)
          ->React.array}
          {keying.open_
            ? <Bubble
                chat
                message={
                  id: "",
                  author: "",
                  name: "",
                  mine: true,
                  marks: keying.marks,
                  drawing: None,
                  waits: false,
                  unheard: false,
                }
                group
                code
                live=true
              />
            : React.null}
        </div>
      </main>
    let controls =
      <div className="flex h-[40%] shrink-0 flex-col">
        <Controls player />
      </div>
    let large = switch large {
    | Some(drawing) => <Large chat drawing onClose={() => enlarges(_ => None)} />
    | None => React.null
    }
    writes
      ? <>
          list
          {playing == None ? children : controls}
          large
        </>
      : drawing
      ? <>
        list
        <Sheet chat place=talk.id onClose={() => draws(_ => false)} />
        large
      </>
      : <>
          list
          // The messages scroll and play, so the key has a place of its own.
          {playing == None
            ? <Touch
                keying closed=player.guards className="relative flex h-[40%] shrink-0 flex-col"
              >
                <Zone
                  on=keying.pressed tall="min-h-0 flex-1" hint={keying.open_ ? "" : "key here"}
                />
                // During a message, the pen goes away.
                {!keying.open_ ? <Draws onClick={() => draws(_ => true)} /> : React.null}
              </Touch>
            : controls}
          {Live.ends.contents == Button
            ? <div className={"shrink-0 px-3 pb-3 " ++ (playing == None ? "" : "invisible")}>
                <Wide onClick=keying.closes> {React.string("Send")} </Wide>
              </div>
            : React.null}
          large
        </>
  })
}

type helper = Off | Writes | Keys

module Dialog = {
  @react.component
  let make = TiliaReact.leaf((~session: Live.session, ~id) => {
    let {chat, rows} = session
    let (code, shows) = React.useState(() => Live.shelf.reads("signs") == Some("on"))
    let (helper, helps) = React.useState(() => Off)
    let (text, types) = React.useState(() => "")
    React.useEffect1(() => {
      chat.opens(id)
      Some(chat.closes)
    }, [id])
    switch chat.talk(id) {
    | None =>
      <main className="flex flex-1 flex-col justify-end gap-4 px-4 pb-8">
        <p className="text-center text-xl text-muted">
          {React.string("This dialog is not on this device yet")}
        </p>
        <Wide onClick={() => go("chat")}> {React.string("Chat")} </Wide>
      </main>
    | Some(talk) =>
      <>
        <header className="mx-3 flex h-20 shrink-0 items-center gap-1.5 border-b border-soft">
          <Back onClick={() => go("chat")} />
          {talk.owns
            ? <button
                ariaLabel={`Add persons to ${talk.title}`}
                onClick={_ => go(`add/${encodeURIComponent(id)}`)}
                className="h-12 min-w-0 truncate font-title text-xl font-semibold underline decoration-soft underline-offset-4"
              >
                {React.string(talk.title)}
              </button>
            : <h1 className="truncate font-title text-xl font-semibold">
                {React.string(talk.title)}
              </h1>}
          {talk.live
            ? <span ariaLabel="connected" className="size-3 shrink-0 rounded-full bg-live" />
            : React.null}
          <span className="flex-1" />
          <Pill
            label="Write the text"
            on={helper != Off}
            onClick={() => helps(h => h == Off ? Writes : Off)}
          >
            {React.string("Aa")}
          </Pill>
          <Pill
            label="Show the signs"
            on=code
            onClick={() => {
              Live.shelf.keeps("signs", code ? "off" : "on")
              shows(on => !on)
            }}
          >
            <Letter letter="r" unit=6 color={code ? "bg-on-chosen" : "bg-sign"} />
          </Pill>
        </header>
        <Network rows />
        {helper == Keys
          ? <Follows
              chat
              place=id
              text
              ended={() => {
                helps(_ => Off)
                types(_ => "")
              }}
            />
          : <Talk chat talk code writes={helper == Writes}>
              <form
                className="flex shrink-0 items-center gap-2 px-3 pb-3"
                onSubmit={event => {
                  event->ReactEvent.Form.preventDefault
                  if Cursor.targets(text) != [] {
                    helps(_ => Keys)
                  }
                }}
              >
                // 16 points or more: iOS zooms on a smaller field.
                <input
                  autoFocus=true
                  ariaLabel="Your text"
                  placeholder="merci"
                  maxLength=60
                  autoCapitalize="none"
                  autoComplete="off"
                  className="h-16 min-w-0 flex-1 rounded-btn border-2 border-sign bg-card px-6 text-2xl outline-none select-text"
                  value=text
                  onChange={event => {
                    let value: string = (event->ReactEvent.Form.target)["value"]
                    types(_ => value)
                  }}
                />
                <button
                  type_="submit"
                  className="h-16 rounded-btn bg-act px-6 font-title text-xl font-semibold text-on-act"
                >
                  {React.string("Key it")}
                </button>
              </form>
            </Talk>}
      </>
    }
  })
}
