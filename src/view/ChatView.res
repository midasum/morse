// The dialogs, the groups, and the live message.

open Ui

let path = id => `chat/${encodeURIComponent(id)}`

/** Nothing is lost with no network: the person must know that it waits. */
module Network = {
  @react.component
  let make = TiliaReact.leaf((~rows: Store.t) =>
    rows.online
      ? React.null
      : <p role="status" className="shrink-0 py-2 text-center text-muted">
          {React.string("No network: your messages wait")}
        </p>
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
          {React.string(Live.shelf.reads("name")->Option.getOr(""))}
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
              ariaLabel={talk.live ? "connected" : "not connected"}
              className={"size-8 shrink-0 rounded-full border-2 " ++ (
                talk.live ? "border-live bg-live" : "border-soft"
              )}
            />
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

/** Give the link of the person: another person opens it, and starts the dialog. */
module Invites = {
  type sent = Not | Copied | Shows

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

  @react.component
  let make = (~me: string) => {
    let link = Live.link(me)
    let (sent, says) = React.useState(() => Not)
    <>
      {sent == Shows
        ? <p className="px-2 text-center break-all text-muted select-text">
            {React.string(link)}
          </p>
        : React.null}
      <button
        type_="button"
        onClick={_ =>
          sends(link)
          ->Promise.thenResolve(copied => says(_ => copied ? Copied : Not))
          ->Promise.catch(_ => Promise.resolve(says(_ => Shows)))
          ->ignore}
        className="h-16 shrink-0 rounded-btn border-2 border-sign px-6 font-title text-xl font-semibold"
      >
        {React.string(sent == Copied ? "The link is copied" : "Send my link")}
      </button>
    </>
  }
}

/** The screen that the link of a person opens. */
module With = {
  @react.component
  let make = TiliaReact.leaf((~chat: Chat.t, ~id) =>
    switch chat.invited(id) {
    | Some({name}) =>
      <main className="flex flex-1 flex-col justify-end gap-8 px-4 pb-8">
        <h1 className="text-center font-title text-4xl font-semibold"> {React.string(name)} </h1>
        <Wide onClick={() => replace(path(chat.starts([id], "")))}>
          {React.string("Start the dialog")}
        </Wide>
      </main>
    | None =>
      <main className="flex flex-1 flex-col justify-end gap-8 px-4 pb-8">
        <p className="text-center text-xl text-muted">
          {React.string("This link shows no other person. It needs the network.")}
        </p>
        <Wide onClick={() => replace("chat")}> {React.string("Chat")} </Wide>
      </main>
    }
  )
}

/** Choose persons: a new dialog, a new group, or more persons for a group. */
module Persons = {
  @react.component
  let make = TiliaReact.leaf((~chat: Chat.t, ~me: string, ~group: option<Chat.talk>=?) => {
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
            <Invites me />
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
                  replace(path(id))
                }}
            >
              {React.string(group != None ? "Add" : makes ? "Make the group" : "Start the dialog")}
            </Wide>
          </div>}
    </>
  })
}

/** A message: a circle, or its signs. A touch plays it. */
module Bubble = {
  @react.component
  let make = (
    ~message: Chat.message,
    ~group,
    ~code,
    ~live=false,
    ~playing=false,
    ~onClick=() => (),
  ) => {
    let {mine, waits} = message
    let who = group && !mine ? message.name->String.slice(~start=0, ~end=1)->String.toUpperCase : ""
    <div className={"flex items-center gap-3 " ++ (mine ? "justify-end" : "")}>
      <button
        ariaLabel={live
          ? "The message now"
          : waits
          ? "Listen to the message. It waits for the network"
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
    </div>
  }
}

/** The key of a dialog: each mark goes live, then the message goes. */
let useSays = (~chat: Chat.t, ~place, ~guide="", ~ended=() => ()) => {
  let id = React.useRef(None)
  let now = () =>
    switch id.current {
    | Some(id) => id
    | None =>
      let fresh = chat.mints()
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

module Talk = {
  @react.component
  let make = TiliaReact.leaf((~chat: Chat.t, ~talk: Chat.talk, ~code, ~writes, ~children) => {
    let (playing, goes) = React.useState(() => None)
    let keying = useSays(~chat, ~place=talk.id)
    React.useEffect0(() => Some(Live.tone.stops))
    // The browser sends the click after the touch that was a mark.
    let plays = (message: Chat.message) =>
      if !keying.takes(true) {
        goes(_ => Some(message.id))
        Live.tone.plays(message.marks, () => goes(_ => None))
      }
    React.useEffect1(() => {
      // The key stops the message that plays.
      if keying.pressed {
        goes(_ => None)
      }
      None
    }, [keying.pressed])
    let {group} = talk
    let list =
      <main
        className={"flex min-h-0 flex-1 flex-col-reverse overflow-y-auto px-5 py-4 " ++ (
          keying.open_ ? "key" : "touch-pan-y"
        )}
      >
        // Reversed around the list, so that it opens on the last message.
        <div className="flex flex-col gap-4">
          {talk.messages
          ->Array.map(message =>
            <Bubble
              key=message.id
              message
              group
              code
              playing={playing == Some(message.id)}
              onClick={() => plays(message)}
            />
          )
          ->React.array}
          {talk.lives
          ->Array.map(message => <Bubble key=message.id message group code live=true />)
          ->React.array}
          {keying.open_
            ? <Bubble
                message={
                  id: "",
                  author: "",
                  name: "",
                  mine: true,
                  marks: keying.marks,
                  waits: false,
                }
                group
                code
                live=true
              />
            : React.null}
        </div>
      </main>
    writes
      ? <>
          list
          children
        </>
      : <>
          <Touch keying className="flex min-h-0 flex-1 flex-col">
            list
            <Zone on=keying.pressed hint={keying.open_ ? "" : "the whole screen is the key"} />
          </Touch>
          {Live.ends.contents == Button
            ? <div className="shrink-0 px-3 pb-3">
                <Wide onClick=keying.closes> {React.string("Send")} </Wide>
              </div>
            : React.null}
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
