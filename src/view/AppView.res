open Ui

@scope("window") @val external listen: (string, unit => unit) => unit = "addEventListener"
@scope("window") @val external unlisten: (string, unit => unit) => unit = "removeEventListener"

let signedIn = () =>
  switch Live.radif.state.value {
  | SignedIn(_) => true
  | _ => false
  }

@react.component
let make = TiliaReact.leaf(() => {
  let (at, goes) = React.useState(address)
  React.useEffect0(() => {
    let follows = () => goes(_ => address())
    listen("hashchange", follows)
    Some(() => unlisten("hashchange", follows))
  })
  <div className="phone">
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
