// The pieces that the screens share. Each target is at least 48 points.

/** A size of the drawing, in points. It grows with the screen (app.css). */
let px = n => (n->Int.toFloat /. 16.)->Float.toString ++ "rem"

@scope(("window", "location")) @val external hash: string = "hash"
/** The place of the app in its address, after "#". */
let address = () => hash->String.replace("#", "")

let go = address => %raw(`address => { window.location.hash = address }`)(address)

/** The marks of one sign. */
module Sign = {
  @react.component
  let make = (~sign, ~unit=6, ~color="bg-sign") =>
    <span className="inline-flex items-center" style={{gap: px(unit)}}>
      {Alphabet.marks(sign)
      ->Array.mapWithIndex((mark, i) =>
        <span
          key={i->Int.toString}
          className={"rounded-full " ++ color}
          style={{height: px(unit), width: px(mark == Alphabet.Dash ? unit * 3 : unit)}}
        />
      )
      ->React.array}
    </span>
}

module Letter = {
  @react.component
  let make = (~letter, ~unit=6, ~color="bg-sign") => <Sign sign={Alphabet.sign(letter)} unit color />
}

/** The signs of a message, by word: 3 units between two letters, 7 between
 two words. */
module Code = {
  @react.component
  let make = (~words, ~unit=6, ~color="bg-sign", ~right=false, ~center=false) =>
    <span
      className={"flex flex-wrap items-center " ++ (
        right ? "justify-end" : center ? "justify-center" : "justify-start"
      )}
      style={{columnGap: px(unit * 7), rowGap: px(unit * 2)}}
    >
      {words
      ->Array.mapWithIndex((word, i) =>
        <span
          key={i->Int.toString}
          className={"flex flex-wrap " ++ (right ? "justify-end" : center ? "justify-center" : "")}
          style={{columnGap: px(unit * 3), rowGap: px(unit * 2)}}
        >
          {word
          ->Array.mapWithIndex((sign, j) => <Sign key={j->Int.toString} sign unit color />)
          ->React.array}
        </span>
      )
      ->React.array}
    </span>
}

/** A text to key. `done` letters are good, and green at once. With `failed`, the
 next one is red. Each letter keeps the place of its sign, so that nothing moves
 when the signs go away. `wrong` is a letter that the app has just erased. */
module Guide = {
  @react.component
  let make = (~text, ~done, ~signs: Keying.signs, ~hidden=false, ~failed=false, ~wrong=?) => {
    let words = Alphabet.words(text)
    let longest = words->Array.reduce(0, (most, word) => Math.Int.max(most, word->String.length))
    let lines = words->Array.length
    let (size, unit) =
      lines > 3 || longest > 6
        ? ("text-3xl", 4)
        : lines > 2
        ? ("text-4xl", 5)
        : longest <= 4
        ? ("text-6xl", 8)
        : ("text-5xl", 5)
    let starts = i =>
      words
      ->Array.slice(~start=0, ~end=i)
      ->Array.reduce(0, (sum, word) => sum + word->String.length)
    <div className={"flex flex-col items-center " ++ (lines > 2 ? "gap-5 short:gap-4" : "gap-6")}>
      {words
      ->Array.mapWithIndex((word, i) =>
        <div
          key={i->Int.toString}
          className={"flex items-start justify-center " ++ (longest > 6 ? "gap-3" : "gap-4")}
        >
          {Alphabet.letters(word)
          ->Array.mapWithIndex((letter, j) => {
            let at = starts(i) + j
            let now = at == done
            <div
              key={j->Int.toString}
              className="relative flex flex-col items-center gap-3 short:gap-2"
            >
              <span
                className={`${size} font-title leading-none uppercase ${hidden
                    ? "min-w-[0.8em] border-b-4 pb-2 text-center "
                    : ""}${at < done
                    ? "border-good font-semibold text-good"
                    : now && failed
                    ? "border-bad font-semibold text-bad"
                    : now
                    ? "border-sign font-semibold text-ink"
                    : "border-faint text-muted"}`}
              >
                {React.string(hidden && at >= done && !(failed && now) ? `\u00a0` : letter)}
              </span>
              <span className={signs == All || (signs == Next && now) ? "flex" : "invisible flex"}>
                <Letter letter unit />
              </span>
              {switch wrong {
              | Some(wrong) if now =>
                <span
                  className={"absolute top-full flex items-center justify-center " ++ (
                    lines > 1 ? "mt-1.5" : "mt-3"
                  )}
                >
                  <Sign sign=wrong unit color="bg-bad" />
                  <span className="absolute -inset-x-2 h-0.5 bg-ink" />
                </span>
              | _ => React.null
              }}
            </div>
          })
          ->React.array}
        </div>
      )
      ->React.array}
    </div>
  }
}

module Pill = {
  @react.component
  let make = (~on=false, ~label, ~onClick, ~children) =>
    <button
      ariaLabel=label
      ariaPressed={on ? #"true" : #"false"}
      onClick={_ => onClick()}
      className={"flex h-12 min-w-15 shrink-0 items-center justify-center rounded-btn border-2 px-4 font-title " ++ (
        on ? "border-chosen bg-chosen text-on-chosen" : "border-soft"
      )}
    >
      children
    </button>
}

/** The large button at the bottom of a screen. */
module Wide = {
  @react.component
  let make = (~onClick, ~children) =>
    <button
      onClick={_ => onClick()}
      className="h-16 w-full glow rounded-btn bg-act font-title text-xl font-semibold text-on-act"
    >
      children
    </button>
}

module Icon = {
  @react.component
  let make = (~label, ~d, ~onClick) =>
    <button
      ariaLabel=label
      onClick={_ => onClick()}
      className="flex size-12 shrink-0 items-center justify-center"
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

/** The top of a game: the way out, and the place of the person. */
module Where = {
  @react.component
  let make = (~onStop, ~children) =>
    <div className="flex items-center">
      <Icon label="Stop" d="M6 6l12 12M18 6L6 18" onClick=onStop />
      <h1 className="flex-1 truncate pr-12 text-center font-title text-lg font-semibold">
        children
      </h1>
    </div>
}

@scope(("window", "history")) @val external back: unit => unit = "back"

/** Go to a screen, and leave this one out of the way back. */
let replace: string => unit = %raw(`address => location.replace("#" + address)`)

module Back = {
  @react.component
  let make = (~onClick) => <Icon label="Back" d="M15 5l-7 7 7 7" onClick />
}

/** A check or a cross: the answer is not a color only. */
module Answer = {
  @react.component
  let make = (~good) =>
    <svg
      viewBox="0 0 24 24"
      className="tells size-16 text-on-answer"
      fill="none"
      stroke="currentColor"
      strokeWidth="2.5"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <path d={good ? "M5 13l4.5 4.5L19 7" : "M7 7l10 10M17 7L7 17"} />
    </svg>
}

/** A triangle: this button plays, it does not record. Its weight is at its
 left, so it moves a little to the right. */
module Triangle = {
  @react.component
  let make = (~className) =>
    <svg viewBox="0 0 24 24" className={"translate-x-[8%] text-on-act " ++ className}>
      <path
        d="M7 4.5v15l12-7.5z"
        fill="currentColor"
        stroke="currentColor"
        strokeWidth="2"
        strokeLinejoin="round"
      />
    </svg>
}

/** The circle that plays, always at the same place under the thumb. It takes
 the color of the answer. */
module Listen = {
  @react.component
  let make = (~playing, ~told=None, ~onClick) =>
    <button
      ariaLabel="Listen"
      onClick={_ => onClick()}
      className={"flex size-32 items-center justify-center rounded-full " ++
      switch told {
      | Some(true) => "bg-good"
      | Some(false) => "bg-bad"
      | None => "glow bg-act"
      } ++ (playing ? " plays" : "")}
    >
      {switch told {
      | Some(good) => <Answer good />
      | None => <Triangle className="size-16" />
      }}
    </button>
}

/** The answers of a round: a dash is good, a dot is wrong. */
module Results = {
  @react.component
  let make = (~results, ~length) =>
    <div className="flex h-3 flex-1 items-center gap-1.5">
      {Array.fromInitializer(~length, k =>
        <span key={k->Int.toString} className="flex flex-1 justify-center">
          {switch results[k] {
          | Some(true) => <span className="tells h-2 w-full rounded-full bg-good" />
          | Some(false) => <span className="tells size-2 rounded-full bg-bad" />
          | None => <span className="h-1.5 w-full rounded-full bg-faint" />
          }}
        </span>
      )->React.array}
    </div>
}

/** The touches of a place go to the key. */
module Touch = {
  @get external timeStamp: ReactEvent.Pointer.t => float = "timeStamp"
  let onCircle: ReactEvent.Pointer.t => bool = %raw(`event => event.target.closest("[data-testid=circle]") !== null`)
  let captures: ReactEvent.Pointer.t => unit = %raw(`event => event.currentTarget.setPointerCapture(event.pointerId)`)

  @react.component
  let make = (~keying: Keying.t, ~closed=false, ~className, ~children) =>
    <div
      className
      onPointerDown={event =>
        if !closed && keying.takes(onCircle(event)) {
          keying.presses(timeStamp(event))
          // The finger can leave the place: its end still comes here.
          captures(event)
        }}
      onPointerUp={event => keying.releases(timeStamp(event))}
      onPointerCancel={_ => keying.cancels()}
      onContextMenu={event => event->ReactEvent.Mouse.preventDefault}
    >
      children
    </div>
}

/** The free place to key. `on` while the finger is down. */
module Zone = {
  @react.component
  let make = (~on, ~hint="key here", ~tall="h-[40%] shrink-0", ~told=None) =>
    <div
      className={`key mx-3 mb-3 flex ${tall} items-center justify-center rounded-box border-2 border-dotted text-lg text-muted ` ++
      switch told {
      | Some(true) => "border-good"
      | Some(false) => "border-bad"
      | None => on ? "border-soft bg-faint" : "border-soft"
      }}
    >
      {switch told {
      | Some(good) =>
        <span
          className={"tells flex size-32 items-center justify-center rounded-full " ++ (
            good ? "bg-good" : "bg-bad"
          )}
        >
          <Answer good />
        </span>
      | None => React.string(hint)
      }}
    </div>
}

module Tabs = {
  @react.component
  let make = (~on) =>
    <nav className="mx-3 flex shrink-0 border-t border-soft">
      {[("chat", "Chat"), ("learn", "Learn"), ("ranking", "Ranking")]
      ->Array.map(((address, label)) =>
        <button
          key=address
          onClick={_ => go(address)}
          className={"flex h-18 flex-1 flex-col items-center justify-center gap-2 font-title " ++ (
            address == on ? "font-semibold" : "text-muted"
          )}
        >
          {React.string(label)}
          <span className={"h-1.5 w-5 rounded-full " ++ (address == on ? "bg-live" : "")} />
        </button>
      )
      ->React.array}
    </nav>
}
