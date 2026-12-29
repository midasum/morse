// The settings: the look, the language, and the end of a message.

open Ui

module Choice = {
  @react.component
  let make = (~title, ~options, ~first, ~onChoose=_ => ()) => {
    let (chosen, chooses) = React.useState(() => first)
    <section>
      <h2 className="mb-3 px-1 text-lg text-muted"> {React.string(title)} </h2>
      <div className="flex flex-col gap-2">
        {options
        ->Array.map(((label, detail)) =>
          <button
            key=label
            ariaPressed={label == chosen ? #"true" : #"false"}
            onClick={_ => {
              chooses(_ => label)
              onChoose(label)
            }}
            className={"flex h-14 items-center gap-4 rounded-btn border-2 px-5 text-xl " ++ (
              label == chosen ? "border-sign bg-card font-semibold" : "border-faint"
            )}
          >
            <span
              className={"size-4 rounded-full " ++ (label == chosen ? "bg-live" : "bg-faint")}
            />
            <span className="flex-1 text-left"> {React.string(label)} </span>
            <span className="font-normal text-muted"> {React.string(detail)} </span>
          </button>
        )
        ->React.array}
      </div>
    </section>
  }
}

/** A theme, drawn with its own colors. */
module Sample = {
  @react.component
  let make = (~theme: Look.theme, ~chosen, ~disabled, ~onClick) =>
    <button
      disabled
      ariaPressed={chosen ? #"true" : #"false"}
      onClick={_ => onClick()}
      className={`theme-${theme.id} sample flex h-22 flex-col items-start justify-between rounded-box border-3 px-3 py-3 ` ++ (
        chosen ? "border-live" : "border-faint"
      )}
    >
      <span className="font-title font-semibold"> {React.string(theme.name)} </span>
      <span className="flex items-center gap-2">
        <span className="size-5 rounded-full border-2 border-sign" />
        <span className="size-5 rounded-full bg-sign" />
        <span className="glow size-5 rounded-full bg-live" />
      </span>
    </button>
}

/** Light, dark or as the system, then a theme for each side. */
module Looks = {
  @react.component
  let make = TiliaReact.leaf(() => {
    let look = Theme.look
    let column = (title, isDark) => {
      let opens = look.opens(isDark)
      <div className={"flex flex-1 flex-col gap-2 " ++ (opens ? "" : "opacity-35 grayscale")}>
        <h3 className="px-1 text-muted"> {React.string(title)} </h3>
        {Look.themes
        ->Array.filter(theme => theme.isDark == isDark)
        ->Array.map(theme =>
          <Sample
            key=theme.id
            theme
            disabled={!opens}
            chosen={theme.id == (isDark ? look.dark : look.light)}
            onClick={() => look.picks(theme.id)}
          />
        )
        ->React.array}
      </div>
    }
    <section>
      <h2 className="mb-3 px-1 text-lg text-muted"> {React.string("Look")} </h2>
      <div className="mb-4 flex gap-2">
        {Look.modes
        ->Array.map(((mode, name)) =>
          <button
            key=name
            ariaPressed={mode == look.mode ? #"true" : #"false"}
            onClick={_ => look.goes(mode)}
            className={"h-14 flex-1 rounded-btn border-2 font-title " ++ (
              mode == look.mode
                ? "border-chosen bg-chosen font-semibold text-on-chosen"
                : "border-soft"
            )}
          >
            {React.string(name)}
          </button>
        )
        ->React.array}
      </div>
      <div className="flex gap-3">
        {column("Dark", true)}
        {column("Light", false)}
      </div>
    </section>
  })
}

@react.component
let make = TiliaReact.leaf(() => <>
  <header className="mx-3 flex h-20 shrink-0 items-center gap-2">
    <Back onClick=back />
    <h1 className="font-title text-2xl font-semibold">
      {React.string(Live.session.value
        ->Option.flatMap(({data: {rows}}) => rows.name(rows.me))
        ->Option.getOr("Settings"))}
    </h1>
  </header>
  <main className="flex min-h-0 flex-1 flex-col gap-8 overflow-y-auto px-4 pb-8 before:mt-auto">
    <Looks />
    <Choice
      title="Language to learn"
      options={Words.languages->Array.map(((_, name)) => (name, ""))}
      first={Words.languages
      ->Array.find(((language, _)) => language == Live.learning.language)
      ->Option.mapOr("", ((_, name)) => name)}
      onChoose={label =>
        Words.languages
        ->Array.find(((_, name)) => name == label)
        ->Option.forEach(((language, _)) => Live.learning.speaks(language))}
    />
    {Live.session.value != None
      ? <>
          <Choice
            title="A message ends"
            first={switch Live.ends.contents {
            | Silence(2000) => "after a short silence"
            | Silence(6000) => "after a long silence"
            | Silence(_) => "after a silence"
            | Button => "with a button"
            }}
            onChoose={label =>
              Live.setsEnds(
                switch label {
                | "after a short silence" => Silence(2000)
                | "after a long silence" => Silence(6000)
                | "with a button" => Button
                | _ => Silence(3000)
                },
              )}
            options=[
              ("after a short silence", "2 s"),
              ("after a silence", "3 s"),
              ("after a long silence", "6 s"),
              ("with a button", ""),
            ]
          />
          <button onClick={_ => Live.leaves()->ignore} className="h-14 shrink-0 text-lg text-muted">
            {React.string("Sign out")}
          </button>
        </>
      : React.null}
  </main>
</>)
