// The ranking of a group, in a language: one number for each person. A touch on a
// person shows their best score at each level.

open Ui

/** A list of the telephone, drawn as a title or a button. */
module Pick = {
  @react.component
  let make = (~label, ~options, ~value, ~onPick, ~className) =>
    <select
      ariaLabel=label
      value
      onChange={event => onPick((event->ReactEvent.Form.target)["value"])}
      className={"h-12 min-w-0 truncate bg-transparent outline-none " ++ className}
    >
      {options
      ->Array.map(((value, name)) =>
        <option key=value value className="bg-card text-ink"> {React.string(name)} </option>
      )
      ->React.array}
    </select>
}

module Line = {
  @react.component
  let make = (~line: Ranking.line) => {
    let (open_, opens) = React.useState(() => false)
    <button
      ariaExpanded=open_
      onClick={_ => opens(open_ => !open_)}
      className={"flex shrink-0 flex-col rounded-box border-3 px-5 text-left " ++ (
        line.me ? "border-live bg-card" : open_ ? "border-faint" : "border-transparent"
      )}
    >
      <span className="flex h-18 w-full items-center gap-5">
        <span className={"min-w-0 flex-1 truncate text-2xl " ++ (line.me ? "font-semibold" : "")}>
          {React.string(line.name)}
        </span>
        <span className="font-title text-2xl font-semibold tabular-nums">
          {React.int(line.score)}
        </span>
      </span>
      {open_
        ? <span className="flex w-full flex-col gap-2 pb-4 text-lg text-muted">
            {line.levels
            ->Array.mapWithIndex((best, i) =>
              <span key={i->Int.toString} className="flex justify-between gap-4">
                <span>
                  {React.string(
                    `${(i + 1)->Int.toString} · ${Words.names[i]->Option.getOr("")}`,
                  )}
                </span>
                <span className="font-title tabular-nums">
                  {React.string(best->Option.mapOr(`–`, best => best->Int.toString))}
                </span>
              </span>
            )
            ->React.array}
          </span>
        : React.null}
    </button>
  }
}

@react.component
let make = TiliaReact.leaf((~session: Live.session) => {
  let {chat, ranking, rows} = session
  let groups = chat.talks->Array.filter(talk => talk.group)
  let (chosen, chooses) = React.useState(() => None)
  let (language, speaks) = React.useState(() => Live.learning.language)
  let group =
    groups
    ->Array.find(group => Some(group.id) == chosen)
    ->Option.orElse(groups[0])
  switch group {
  | None =>
    <>
      <main className="flex flex-1 flex-col justify-end gap-6 px-4 pb-8">
        <p className="text-center text-xl text-muted">
          {React.string("A ranking is in a group. Make one with your friends.")}
        </p>
        <Wide onClick={() => go("new")}> {React.string("Make a group")} </Wide>
      </main>
      <Tabs on="ranking" />
    </>
  | Some(group) =>
    <>
      <header className="flex h-20 shrink-0 items-center justify-between gap-3 px-5">
        <Pick
          label="Group"
          options={groups->Array.map(group => (group.id, group.title))}
          value=group.id
          onPick={id => chooses(_ => Some(id))}
          className="flex-1 font-title text-2xl font-semibold"
        />
        <Pick
          label="Language"
          options={Words.languages->Array.map(((language, name)) => (
            Learning.code(language),
            name,
          ))}
          value={Learning.code(language)}
          onPick={code =>
            Words.languages
            ->Array.find(((language, _)) => Learning.code(language) == code)
            ->Option.forEach(((language, _)) => speaks(_ => language))}
          className="rounded-btn border-2 border-soft px-3 font-title"
        />
      </header>
      <ChatView.Network rows />
      <main className="flex min-h-0 flex-1 flex-col gap-2 overflow-y-auto px-4">
        {ranking.lines(group.id, language)
        ->Array.map(line => <Line key=line.id line />)
        ->React.array}
        <p className="mt-4 text-center text-muted">
          {React.string("The best scores of the letters game. Touch a person to see each level.")}
        </p>
      </main>
      <Tabs on="ranking" />
    </>
  }
})
