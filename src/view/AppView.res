open Ui

@scope("window") @val external listen: (string, unit => unit) => unit = "addEventListener"
@scope("window") @val external unlisten: (string, unit => unit) => unit = "removeEventListener"

let signedIn = () =>
  switch Live.radif.state.value {
  | SignedIn(_) => true
  | _ => false
  }

/** The storage of the browser failed. The person can close it. */
module Unkept = {
  @react.component
  let make = TiliaReact.leaf(() =>
    Live.unkept.value
      ? <div role="alert" className="flex shrink-0 items-center bg-card py-2 pl-4 text-lg">
          <p className="flex-1">
            {React.string(
              "This device cannot keep new messages. Is its storage full? Stay online until they are sent.",
            )}
          </p>
          <Icon label="Close" d="M6 6l12 12M18 6L6 18" onClick={() => Live.setsUnkept(false)} />
        </div>
      : React.null
  )
}

/** The message of the maker, with the way to the drawings of the person. */
module Says = {
  @react.component
  let make = TiliaReact.leaf(() =>
    switch Live.notice.value {
    | None => React.null
    | Some({text, date}) =>
      <div role="alert" className="flex shrink-0 items-start bg-card py-2 pl-5 text-lg">
        <div className="max-h-[30vh] min-w-0 flex-1 overflow-y-auto py-2">
          {date->Option.mapOr(React.null, date =>
            <p className="font-semibold"> {React.string(Notice.day(date))} </p>
          )}
          <p className="break-words whitespace-pre-line"> {React.string(text)} </p>
          {Live.session.value->Option.mapOr(false, ({data: {chat}}) => chat.drawings() != [])
            ? <button
                onClick={_ => go("settings")} className="h-12 underline underline-offset-4"
              >
                {React.string("Download my drawings")}
              </button>
            : React.null}
        </div>
        <Icon label="Close" d="M6 6l12 12M18 6L6 18" onClick=Live.closesNotice />
      </div>
    }
  )
}

/** A new version came during the work of the person. */
module Renews = {
  @react.component
  let make = TiliaReact.leaf(() =>
    Live.update.waits
      ? <div role="status" className="flex shrink-0 items-center gap-3 bg-card py-2 pr-3 pl-5">
          <p className="flex-1 text-lg"> {React.string("New version")} </p>
          <Pill label="Update" onClick=Live.updates> {React.string("Update")} </Pill>
        </div>
      : React.null
  )
}

@react.component
let make = TiliaReact.leaf(() => {
  let (at, goes) = React.useState(Link.address)
  React.useEffect0(() => {
    let follows = () => goes(_ => Link.address())
    listen("hashchange", follows)
    Some(() => unlisten("hashchange", follows))
  })
  <div className="phone">
    <Unkept />
    <Renews />
    <Says />
    {switch (Live.session.value, at->String.split("/")->Array.map(decodeURIComponent)) {
    | (_, ["learn"]) => <LearnView.Levels />
    | (_, ["learn", "play"]) => <LearnView.Round />
    | (_, ["learn", "letters"]) => <LettersView />
    | (_, ["learn", number]) => <LearnView.Level number />
    | (_, ["settings"]) => <SettingsView />
    // The surface of the drawings needs no sign-in.
    | (_, ["draw"]) => <ChatView.Draw />
    // The game needs no sign-in.
    | (None, [""]) => <LearnView.Levels />
    | (None, ["with", link]) => <WhoView link />
    | (None, _) =>
      <>
        <WhoView />
        <Tabs on="chat" />
      </>
    | (Some({data: session}), _) if session.rows.unnamed => <WhoView.Name rows=session.rows />
    | (Some({data: session}), path) =>
      switch path {
      | ["sign-in"] if signedIn() => <ChatView.List session />
      | ["sign-in"] => <WhoView />
      | ["ranking"] => <RankingView session />
      | ["new"] => <ChatView.Persons key="new" chat=session.chat />
      | ["with", id] => <ChatView.With key=id chat=session.chat link=id />
      | ["add", id] =>
        switch session.chat.talk(id) {
        | Some(group) => <ChatView.Persons key=id chat=session.chat group />
        | None => <ChatView.List session />
        }
      | ["chat", id] => <ChatView.Dialog key=id session id />
      | _ => <ChatView.List session />
      }
    }}
  </div>
})
