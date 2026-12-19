// The learning game: the levels, the rounds and the end of a round.

open Ui

let learning = Live.learning

module Levels = {
  @react.component
  let make = TiliaReact.leaf(() => {
    let language =
      Words.languages
      ->Array.find(((language, _)) => language == learning.language)
      ->Option.mapOr("", ((_, name)) => name)
    <>
      <header className="flex h-20 shrink-0 items-center justify-between px-5">
        <h1 className="font-title text-2xl font-semibold"> {React.string("Learn")} </h1>
        <Pill label="Language" onClick={() => go("settings")}> {React.string(language)} </Pill>
      </header>
      <main className="flex min-h-0 flex-1 flex-col gap-3 overflow-y-auto px-4 pb-4 before:mt-auto">
        {learning.levels
        ->Array.map(level =>
          <button
            key={level.number->Int.toString}
            disabled={!level.open_}
            onClick={_ => go(`learn/${level.number->Int.toString}`)}
            className={"flex max-h-32 min-h-20 flex-1 shrink-0 items-center gap-4 rounded-box px-5 text-left " ++
            (level.now ? "border-3 border-live bg-card" : "border-2 border-faint") ++ (
              level.open_ ? "" : " text-soft"
            )}
          >
            <span className="w-6 text-center font-title text-3xl font-semibold">
              {React.int(level.number)}
            </span>
            <span className="min-w-0 flex-1">
              <span className="block truncate text-xl">
                {React.string(level.words->Array.slice(~start=0, ~end=4)->Array.join(` · `))}
              </span>
              <span className={"block " ++ (level.open_ ? "text-muted" : "")}>
                {React.string(
                  level.name ++ level.best->Option.mapOr("", best => ` · ${Times.text(best)}`),
                )}
              </span>
            </span>
            {level.open_
              ? <span
                  ariaLabel={`${level.done->Int.toString} rounds of 5`} className="flex gap-1.5"
                >
                  {Array.fromInitializer(
                    ~length=Rounds.last,
                    k =>
                      <span
                        key={k->Int.toString}
                        className={"size-3 rounded-full border-2 " ++ (
                          k < level.done ? "border-sign bg-sign" : "border-soft"
                        )}
                      />,
                  )->React.array}
                </span>
              : React.null}
          </button>
        )
        ->React.array}
      </main>
      {Live.chats ? <Tabs on="learn" /> : React.null}
    </>
  })
}

/** The rounds of a level: the person chooses one. */
module Level = {
  @react.component
  let make = TiliaReact.leaf((~number) =>
    switch learning.levels->Array.find(level => level.number->Int.toString == number) {
    | None => <Levels />
    | Some(level) =>
      <>
        <header className="flex h-20 shrink-0 items-center gap-2 pr-5 pl-3">
          <Back onClick={() => go("learn")} />
          <h1 className="flex-1 font-title text-2xl font-semibold">
            {React.string(`Level ${number}`)}
          </h1>
          <p className="text-lg text-muted"> {React.string(level.name)} </p>
        </header>
        <main
          className="flex min-h-0 flex-1 flex-col gap-3 overflow-y-auto px-4 pb-8 before:mt-auto"
        >
          <button
            onClick={_ => {
              learning.finds(level.number)
              go("learn/letters")
            }}
            className="flex max-h-32 min-h-20 flex-1 shrink-0 items-center gap-4 rounded-box border-2 border-sign px-5 text-left"
          >
            <span ariaHidden=true className="grid w-6 grid-cols-2 gap-1">
              {Array.fromInitializer(~length=4, k =>
                <span key={k->Int.toString} className="aspect-square rounded-xs bg-sign" />
              )->React.array}
            </span>
            <span className="min-w-0 flex-1">
              <span className="block truncate text-xl"> {React.string("Letters")} </span>
              <span className="block truncate text-muted">
                {React.string("a game: hear it, touch it")}
              </span>
            </span>
            {level.letters->Option.mapOr(React.null, score =>
              <span className="shrink-0 font-title text-xl font-semibold"> {React.int(score)} </span>
            )}
          </button>
          {level.rounds
          ->Array.map(round =>
            <button
              key={round.number->Int.toString}
              disabled={!round.open_}
              onClick={_ => {
                learning.opens(level.number, round.number)
                go("learn/play")
              }}
              className={"flex max-h-32 min-h-20 flex-1 shrink-0 items-center gap-4 rounded-box px-5 text-left " ++
              (round.now ? "border-3 border-live bg-card" : "border-2 border-faint") ++ (
                round.open_ ? "" : " text-soft"
              )}
            >
              <span className="w-6 text-center font-title text-3xl font-semibold">
                {React.int(round.number)}
              </span>
              <span className="min-w-0 flex-1">
                <span className="block truncate text-xl"> {React.string(round.name)} </span>
                <span className={"block truncate " ++ (round.open_ ? "text-muted" : "")}>
                  {React.string(round.does)}
                </span>
              </span>
              {switch round.best {
              | Some({correct, time}) =>
                <span className="shrink-0 text-right">
                  <span className="block font-title text-xl font-semibold">
                    {React.string(`${correct->Int.toString}/${Rounds.length->Int.toString}`)}
                  </span>
                  {time->Option.mapOr(
                    React.null,
                    time =>
                      <span className="block text-muted"> {React.string(Times.text(time))} </span>,
                  )}
                </span>
              | None if round.now =>
                <span className="shrink-0 font-title text-lg font-semibold text-live">
                  {React.string("next")}
                </span>
              | None => React.null
              }}
            </button>
          )
          ->React.array}
        </main>
      </>
    }
  )
}

/** Stop the round: back to the rounds of its level. */
let leaves = (play: Play.t) => go(`learn/${play.level->Int.toString}`)

/** The way out, the answers, and what to do. */
module Head = {
  @react.component
  let make = (~play: Play.t, ~label) =>
    <header className="shrink-0 px-3 pt-3">
      <div
        ariaLabel={`Question ${(play.at + 1)->Int.toString} of ${Rounds.length->Int.toString}`}
        className="flex items-center gap-2 pr-4"
      >
        <Icon label="Stop" d="M6 6l12 12M18 6L6 18" onClick={() => leaves(play)} />
        <Results results=play.results length=Rounds.length />
      </div>
      <p className="mt-3 text-center text-xl text-muted"> {React.string(label)} </p>
    </header>
}

/** The answer on the screen: good or wrong. */
let told = (play: Play.t) =>
  switch play.moment {
  | Told(_) => Some(play.good)
  | _ => None
  }

let signs = text => Morse.words(text)->Array.map(word => Morse.letters(word)->Array.map(Morse.sign))

/** The words of the level with their signs, before a round. A touch plays one. */
module Meeting = {
  @react.component
  let make = TiliaReact.leaf((~play: Play.t) => {
    let phrases = play.words->Array.some(word => word->String.length > 5)
    <>
      <header className="flex shrink-0 items-center gap-2 px-3 pt-3">
        <Icon label="Stop" d="M6 6l12 12M18 6L6 18" onClick={() => leaves(play)} />
        <h1 className="font-title text-xl font-semibold">
          {React.string(`Level ${play.level->Int.toString}`)}
        </h1>
        <p className="flex-1 pr-3 text-right text-muted">
          {React.string("Touch a word to hear it")}
        </p>
      </header>
      <main
        className={"grid min-h-0 flex-1 auto-rows-[minmax(5rem,1fr)] gap-3 overflow-y-auto px-4 py-4 " ++ (
          phrases ? "grid-cols-1" : "grid-cols-2"
        )}
      >
        {play.words
        ->Array.map(word => {
          let now = play.playing == Some(word)
          <button
            key=word
            onClick={_ => play.meets(word)}
            className={"flex min-h-20 flex-col items-center justify-center gap-3 rounded-box border-2 px-3 py-3 " ++ (
              now ? "glow border-live bg-card" : "border-soft bg-card"
            )}
          >
            <span className={"font-title leading-none " ++ (phrases ? "text-2xl" : "text-5xl")}>
              {React.string(word)}
            </span>
            <Code
              center=true
              words={signs(word)}
              unit={phrases ? 4 : 7}
              color={now ? "bg-live" : "bg-sign"}
            />
          </button>
        })
        ->React.array}
      </main>
      <div className="shrink-0 px-4 pb-8">
        <Wide onClick=play.begins> {React.string(`Start round ${play.round->Int.toString}`)} </Wide>
      </div>
    </>
  })
}

/** The signs of the word, while it plays. */
module Signs = {
  @react.component
  let make = (~word) => {
    let long = word->String.length > 3
    <div className={long ? "mb-12 px-2" : "mb-24"}>
      <Code center=true words={signs(word)} unit={long ? 7 : 13} color="bg-live" />
    </div>
  }
}

/** Four words. A good answer is lit, and a wrong one stays crossed out. */
module Choices = {
  @react.component
  let make = TiliaReact.leaf((~play: Play.t) => {
    let told = switch play.moment {
    | Told(answer) => Some(answer)
    | _ => None
    }
    <div className="grid w-full grid-cols-2 gap-3">
      {play.choices
      ->Array.map(word =>
        <button
          key=word
          disabled={told != None || play.refused->Array.includes(word)}
          onClick={_ => play.chooses(word)}
          className={"h-28 rounded-box border-2 px-2 font-title leading-tight short:h-18 " ++
          (word->String.length > 8
            ? "text-xl "
            : word->String.length > 5
            ? "text-2xl "
            : "text-4xl ") ++ (
            told == Some(word) && play.good
              ? "border-good bg-good font-semibold text-on-answer"
              : play.refused->Array.includes(word)
              ? "border-bad text-bad line-through"
              : "border-soft bg-card"
          )}
        >
          {React.string(word)}
        </button>
      )
      ->React.array}
    </div>
  })
}

/** Rounds 1 and 2: the circle never moves. The choices show above it when the
 sound ends. */
module Listens = {
  @react.component
  let make = TiliaReact.leaf((~play: Play.t) =>
    <main className="flex min-h-0 flex-1 flex-col justify-end gap-8 px-4 pb-10 short:gap-4">
      <div className="flex min-h-0 flex-1 items-end justify-center">
        {switch play.moment {
        | Plays if play.signs => <Signs word=play.word />
        | Answers | Told(_) => <Choices play />
        | _ => React.null
        }}
      </div>
      <div className="flex shrink-0 justify-center">
        <Listen playing={play.moment == Plays} told={told(play)} onClick=play.plays />
      </div>
    </main>
  )
}

/** Rounds 3, 4 and 5: the letters light up one by one. After a wrong letter,
 the good ones stay, and the person keys this letter again. */
module Keys = {
  @react.component
  let make = TiliaReact.leaf((~play: Play.t) => {
    let keying = Live.useKeying(~guide=play.word, ~onMessage=play.keyed, ~onWrong=play.misses)
    let told = told(play)
    let failed = keying.wrong != None
    <>
      <main className="flex min-h-0 flex-1 items-center justify-center">
        <Guide
          text=play.word
          done={told == Some(true) ? 99 : keying.done}
          signs={told == Some(true) || !(play.signs || failed) ? Hidden : keying.signs}
          hidden={play.round == 4}
          failed
          wrong=?keying.wrong
        />
      </main>
      {play.round == 4
        ? <div className="flex shrink-0 justify-end px-4 pb-3">
            <button
              ariaLabel="Listen again"
              disabled={told != None}
              onClick={_ => play.plays()}
              className="glow flex size-16 items-center justify-center rounded-full bg-act"
            >
              <Triangle className="size-8" />
            </button>
          </div>
        : React.null}
      // Only the zone here, not the screen: the small circle is above it.
      <div className="flex h-[42%] shrink-0 flex-col">
        <Touch keying closed={told != None} className="key flex min-h-0 flex-1 flex-col">
          <Zone on=keying.pressed tall="flex-1" told />
        </Touch>
      </div>
    </>
  })
}

module RoundEnd = {
  @react.component
  let make = TiliaReact.leaf((~play: Play.t) => {
    let opens = play.passed && play.round == Rounds.last
    let last = opens && play.level == Progress.levels
    <>
      <main className="flex min-h-0 flex-1 flex-col items-center justify-center gap-6">
        <p className="glow-text font-title text-8xl font-semibold text-live">
          {React.int(play.correct)}
          <span className="text-4xl font-normal text-muted">
            {React.string(` of ${Rounds.length->Int.toString}`)}
          </span>
        </p>
        <div className="flex w-64">
          <Results results=play.results length=Rounds.length />
        </div>
        <p className="text-2xl">
          {React.string(
            `+ ${play.points->Int.toString} points` ++ (
              // Only a round with no fail has a time.
              play.correct == Rounds.length ? ` · ${Times.text(play.time)}` : ""
            ),
          )}
        </p>
        <div ariaLabel={`Round ${play.round->Int.toString} of 5`} className="flex gap-3">
          {Array.fromInitializer(~length=Rounds.last, k =>
            <span
              key={k->Int.toString}
              className={"size-5 rounded-full border-2 " ++ (
                k == play.round - 1 && play.passed
                  ? "border-live bg-live"
                  : k < play.round - 1
                  ? "border-sign bg-sign"
                  : "border-soft"
              )}
            />
          )->React.array}
        </div>
        {switch learning.finished {
        | Some({time, best}) =>
          <p className="text-2xl font-semibold">
            {React.string(
              `Level ${play.level->Int.toString} in ${Times.text(time)}` ++ (
                best ? " · your best" : ""
              ),
            )}
          </p>
        | None if opens =>
          <p className="text-xl text-muted">
            {React.string("A level has a time when its five rounds have no fail")}
          </p>
        | None => React.null
        }}
        <p className="text-xl text-muted">
          {React.string(
            last
              ? "You passed the last level"
              : opens
              ? `Level ${(play.level + 1)->Int.toString} is open`
              : play.passed
              ? ""
              : `${Rounds.enough->Int.toString} correct answers pass the round`,
          )}
        </p>
      </main>
      <div className="flex shrink-0 flex-col gap-3 px-4 pb-8">
        <Wide onClick=learning.goes>
          {React.string(
            last
              ? "Levels"
              : opens
              ? `Level ${(play.level + 1)->Int.toString}`
              : play.passed
              ? "Next round"
              : "Again",
          )}
        </Wide>
        <button onClick={_ => leaves(play)} className="h-14 text-lg text-muted">
          {React.string("Stop here")}
        </button>
      </div>
    </>
  })
}

module Round = {
  @react.component
  let make = TiliaReact.leaf(() => {
    // The person left, or opened this address with no round.
    React.useEffect0(() => Some(learning.stops))
    let none = learning.play == None
    React.useEffect1(() => {
      if none {
        go("learn")
      }
      None
    }, [none])
    switch learning.play {
    | None => React.null
    | Some({moment: Ended} as play) => <RoundEnd play />
    | Some({moment: Meets} as play) => <Meeting play />
    | Some(play) =>
      let label = switch (play.moment, play.round) {
      | (Told(_), _) if play.good => play.missed ? "You have it" : "Good"
      | (Told(_), 1 | 2) => "Not this one"
      | (Told(_), _) => "Not this sign"
      | (Ready, _) => `Round ${play.round->Int.toString}: press play to start`
      | (Plays, _) => "Listen"
      | _ if play.missed => "Try again"
      | (_, 1 | 2) => "Choose, or listen again"
      | (_, 3) => "Key what you see"
      | (_, 4) => "Repeat it"
      | _ => "Key it from memory"
      }
      <>
        <Head play label />
        {switch play.moment {
        | Ready | Plays if play.round == 4 =>
          <>
            <main className="flex min-h-0 flex-1 items-end justify-center px-4">
              {play.moment == Plays && play.signs ? <Signs word=play.word /> : React.null}
            </main>
            <div className="flex shrink-0 justify-center pb-10">
              <Listen playing={play.moment == Plays} onClick=play.plays />
            </div>
          </>
        | _ if Rounds.keys(play.round) => <Keys key={play.at->Int.toString} play />
        | _ => <Listens play />
        }}
      </>
    }
  })
}
