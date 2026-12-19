open Ui

@scope("window") @val external listen: (string, unit => unit) => unit = "addEventListener"
@scope("window") @val external unlisten: (string, unit => unit) => unit = "removeEventListener"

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
    | (None, _) if Live.chats => <WhoView />
    | (_, ["learn"]) => <LearnView.Levels />
    | (_, ["learn", "play"]) => <LearnView.Round />
    | (_, ["learn", "letters"]) => <LettersView />
    | (_, ["learn", number]) => <LearnView.Level number />
    | (_, ["settings"]) => <SettingsView />
    | (None, _) => <LearnView.Levels />
    | (Some({data: session}), path) =>
      switch path {
      | ["ranking"] => <RankingView session />
      | ["new"] => <ChatView.Persons key="new" chat=session.chat me=session.rows.me />
      | ["with", id] => <ChatView.With key=id chat=session.chat id />
      | ["add", id] =>
        switch session.chat.talk(id) {
        | Some(group) => <ChatView.Persons key=id chat=session.chat me=session.rows.me group />
        | None => <ChatView.List session />
        }
      | ["chat", id] => <ChatView.Dialog key=id session id />
      | _ => <ChatView.List session />
      }
    }}
  </div>
})
