// The letters game: the person hears a letter, and touches it.

open Ui

let learning = Live.learning

let percent = value => (Math.min(1., value) *. 100.)->Float.toFixed(~digits=1) ++ "%"

/** The bar now over its highest point, and the time left under them. */
module Bar = {
  @react.component
  let make = TiliaReact.leaf((~game: Letters.t) =>
    <div className="flex flex-1 flex-col gap-1.5">
      <div className="relative h-4 overflow-hidden rounded-full bg-faint">
        <div
          className="absolute inset-y-0 left-0 bg-good opacity-40"
          style={{width: percent(game.highest)}}
        />
        <div className="absolute inset-y-0 left-0 bg-good" style={{width: percent(game.bar)}} />
      </div>
      <div className="h-1 overflow-hidden rounded-full bg-faint">
        <div className="h-full bg-sign" style={{width: percent(game.left)}} />
      </div>
    </div>
  )
}

module Points = {
  @react.component
  let make = TiliaReact.leaf((~game: Letters.t) =>
    <span className="w-16 text-right font-title text-xl font-semibold tabular-nums">
      {React.int(game.score)}
    </span>
  )
}

/** Gives the heat of the game to the styles of what is inside (app.css). */
module Heat = {
  let style: float => JsxDOMStyle.t = %raw(`heat => ({ "--heat": heat.toFixed(2) })`)

  @react.component
  let make = TiliaReact.leaf((~game: Letters.t, ~children) =>
    <main
      className={"flex min-h-0 flex-1 flex-col justify-end px-4 pb-8 " ++ (
        game.excited ? "hot excited" : game.heat > 0. ? "hot" : ""
      )}
      style={style(game.heat)}
    >
      children
    </main>
  )
}

/** A letter goes, or a full word: it grows and fades, and its marks fly away. */
module Burst = {
  @react.component
  let make = (~text) => {
    let marks = Alphabet.letters(text)->Array.flatMap(letter => Alphabet.marks(Alphabet.sign(letter)))
    <span ariaHidden=true className="burst pointer-events-none absolute inset-0 z-10">
      <span
        className="grows absolute inset-0 flex items-center justify-center font-title text-4xl leading-none font-semibold text-good uppercase"
      >
        {React.string(text)}
      </span>
      {Array.fromInitializer(~length=8, k =>
        <span
          key={k->Int.toString}
          className="absolute top-1/2 left-1/2"
          style={{transform: `rotate(${(k * 45 + 22)->Int.toString}deg)`}}
        >
          <span
            className={"flies block h-2 rounded-full bg-good " ++ (
              marks[mod(k, marks->Array.length)] == Some(Alphabet.Dash) ? "w-6" : "w-2"
            )}
          />
        </span>
      )->React.array}
    </span>
  }
}

/** The marks of a word fill one by one, with the sound. */
module Fills = {
  @react.component
  let make = (~word, ~dot) => {
    let timing = Alphabet.timing(word, dot)
    let begins = i => timing->Array.slice(~start=0, ~end=i)->Array.reduce(30, (sum, ms) => sum + ms)
    let letters = Alphabet.letters(word)->Array.map(letter => Alphabet.marks(Alphabet.sign(letter)))
    let before = j =>
      letters
      ->Array.slice(~start=0, ~end=j)
      ->Array.reduce(0, (sum, marks) => sum + marks->Array.length)
    let unit = switch letters->Array.length {
    | 1 => 16
    | 2 | 3 | 4 => 8
    | _ => 6
    }
    <span
      className="flex flex-wrap items-center justify-center"
      style={{columnGap: px(unit * 3), rowGap: px(unit * 2)}}
    >
      {letters
      ->Array.mapWithIndex((marks, j) =>
        <span key={j->Int.toString} className="flex items-center" style={{gap: px(unit)}}>
          {marks
          ->Array.mapWithIndex((mark, i) => {
            let at = 2 * (before(j) + i)
            <span
              key={i->Int.toString}
              className="overflow-hidden rounded-full bg-faint"
              style={{height: px(unit), width: px(mark == Alphabet.Dash ? unit * 3 : unit)}}
            >
              <span
                className="fills block size-full rounded-full bg-live"
                style={{
                  animationDelay: `${begins(at)->Int.toString}ms`,
                  animationDuration: `${timing[at]->Option.getOr(0)->Int.toString}ms`,
                }}
              />
            </span>
          })
          ->React.array}
        </span>
      )
      ->React.array}
    </span>
  }
}

/** The letters found, and the next one when the person needs it. */
module Spelling = {
  @react.component
  let make = TiliaReact.leaf((~game: Letters.t) => {
    let long = game.word->String.length > 4
    <span
      className={"flex h-18 items-center font-title leading-none font-semibold uppercase " ++ (
        long ? "gap-2 text-4xl" : "gap-4 text-7xl"
      )}
    >
      {Alphabet.letters(game.word)
      ->Array.mapWithIndex((letter, i) =>
        i < game.done
          ? <span key={`${i->Int.toString} found`} className="tells text-good">
              {React.string(letter)}
            </span>
          : i == game.done && game.help == Letter
          ? <span key={`${i->Int.toString} help`} className="tells glow-text text-live">
            {React.string(letter)}
          </span>
          : game.words
          ? <span key={i->Int.toString} className="size-3 rounded-full bg-faint" />
          : React.null
      )
      ->React.array}
    </span>
  })
}

/** What happens above the grid while a word plays: a circle, then its marks, and
 the next letter last. The circle tells nothing of the marks. */
module Stage = {
  @react.component
  let make = TiliaReact.leaf((~game: Letters.t) => {
    let over = game.done >= game.word->String.length
    let marks = !over && game.help != Nothing
    <div className="relative flex min-h-0 flex-1 flex-col items-center justify-center gap-5">
      {game.words || marks ? <Spelling game /> : React.null}
      {marks
        ? <Fills key={game.plays->Int.toString} word=game.word dot=game.unit />
        : <span className={"size-14 rounded-full bg-sign " ++ (game.sounds ? "plays" : "")} />}
      {game.words && over && game.word != ""
        ? <Burst key={game.count->Int.toString} text=game.word />
        : React.null}
    </div>
  })
}

/** One place of the grid. A letter never moves. It goes when the finger comes
 down. */
module Place = {
  /** A click with no finger: a keyboard, or a screen reader. */
  @get external detail: ReactEvent.Mouse.t => int = "detail"

  @react.component
  let make = TiliaReact.leaf((~game: Letters.t, ~letter, ~at) =>
    <div className="relative flex h-24 items-center justify-center short:h-18">
      {switch letter {
      | None => <span className="size-1.5 rounded-full bg-faint" />
      | Some(letter) =>
        <button
          key=letter
          onPointerDown={_ => game.touches(letter)}
          onClick={event =>
            if detail(event) == 0 {
              game.touches(letter)
            }}
          className="comes size-full"
        >
          // The square shakes, and its button stays still under the finger.
          <span
            className={"shakes flex size-full items-center justify-center rounded-box border-2 bg-card font-title text-4xl leading-none uppercase " ++ (
              game.wrong == Some(letter) ? "border-bad text-bad" : "warms border-soft"
            )}
            // The shake, then the colors: they run over the grid as a wave.
            style={{
              animationDelay: `${(at * -70)->Int.toString}ms, ${(at * -130)->Int.toString}ms`,
            }}
          >
            {React.string(letter)}
          </span>
        </button>
      }}
      {switch game.found {
      | Some(found) if Grid.place(found) == at =>
        <Burst key={game.count->Int.toString} text=found />
      | _ => React.null
      }}
    </div>
  )
}

module End = {
  @react.component
  let make = TiliaReact.leaf((~game: Letters.t, ~leaves) =>
    <>
      <main className="flex min-h-0 flex-1 flex-col items-center justify-center gap-6">
        <p className="glow-text font-title text-8xl font-semibold text-live">
          {React.int(game.score)}
        </p>
        <p className="text-2xl">
          {React.string(
            `${game.count->Int.toString} letters · + ${Learning.worth(
                game.score,
              )->Int.toString} points`,
          )}
        </p>
      </main>
      <div className="flex shrink-0 flex-col gap-3 px-4 pb-8">
        <Wide onClick={() => learning.finds(game.level)}> {React.string("Again")} </Wide>
        <button onClick={_ => leaves()} className="h-14 text-lg text-muted">
          {React.string("Stop here")}
        </button>
      </div>
    </>
  )
}

@react.component
let make = TiliaReact.leaf(() => {
  // The person left, or opened this address with no game.
  React.useEffect0(() => Some(learning.stops))
  let none = learning.letters == None
  React.useEffect1(() => {
    if none {
      go("learn")
    }
    None
  }, [none])
  switch learning.letters {
  | None => React.null
  | Some(game) =>
    let leaves = () => go(`learn/${game.level->Int.toString}`)
    switch game.moment {
    | Ended => <End game leaves />
    | moment =>
      <>
        <header className="shrink-0 px-3 pt-3">
          <Where onStop=leaves>
            {React.string(`Level ${game.level->Int.toString} · Letters`)}
          </Where>
          <div className="flex items-center gap-2 px-3 pt-1">
            <Bar game />
            <Points game />
          </div>
          <p className="mt-3 text-center text-xl text-muted">
            {React.string(
              moment != Ready
                ? "Listen"
                : game.words
                ? "Touch the letters of each word, in order"
                : "Touch each letter that you hear",
            )}
          </p>
        </header>
        {moment == Ready
          ? <main className="flex min-h-0 flex-1 flex-col items-center justify-end pb-10">
              <Listen playing=false onClick=game.begins />
            </main>
          : <Heat game>
              <Stage game />
              <div className="grid grid-cols-3 gap-3">
                {game.places
                ->Array.mapWithIndex((letter, i) =>
                  <Place key={i->Int.toString} game letter at=i />
                )
                ->React.array}
              </div>
            </Heat>}
      </>
    }
  }
})
