// What a person learned in one language: as the device keeps it, and as the Home
// of the person has it.

type t = {
  progress: Progress.t,
  times: Times.t,
  scores: Scores.t,
  /** The questions in a round, for these scores. They mean nothing beside the
   scores of another length. */
  length: int,
  known: Known.t,
  /** The best score of the letters game, for each level. */
  letters: array<option<int>>,
}

let code = (language: Words.language) =>
  switch language {
  | Fr => "Fr"
  | En => "En"
  | De => "De"
  }
let languages = Words.languages->Array.map(((language, _)) => language)

/** The best score of the letters game, for each level: "636 - - - -". */
let readsLetters = text => {
  let scores = text->String.split(" ")->Array.map(score => Int.fromString(score))
  Array.fromInitializer(~length=Progress.levels, i => scores[i]->Option.flatMap(score => score))
}
let writesLetters = letters =>
  letters->Array.map(score => score->Option.mapOr("-", n => n->Int.toString))->Array.join(" ")

let none = {
  progress: Progress.start,
  times: Times.none,
  scores: Scores.none,
  length: Rounds.length,
  known: Known.none(),
  letters: readsLetters(""),
}

// === Two devices

// The join has no order and can run again: two devices give the same result.
// Only the run of a level has an order, and a device never sends it.
let joins = (a, b) => {
  progress: Progress.joins(a.progress, b.progress),
  times: Times.joins(a.times, b.times),
  scores: a.length == b.length
    ? Scores.joins(a.scores, b.scores)
    : a.length > b.length
    ? a.scores
    : b.scores,
  length: Math.Int.max(a.length, b.length),
  known: Known.joins(a.known, b.known),
  letters: a.letters->Array.mapWithIndex((score, i) =>
    switch (score, b.letters[i]->Option.flatMap(score => score)) {
    | (Some(a), Some(b)) => Some(Math.Int.max(a, b))
    | (Some(_), None) => score
    | (None, other) => other
    }
  ),
}

// === On the device

// These names are on the phones of other persons: they cannot change. Nobody
// signed in is "". Each person has their own keys.
let key = (~who, name, language) => {
  // A score counts only beside the scores of rounds with the same length.
  let name = name == "scores" ? `scores ${Rounds.length->Int.toString}` : name
  let key = `${name} ${code(language)}`
  who == "" ? key : `of ${who} ${key}`
}

let names = ["progress", "times", "scores", "known", "letters"]

let reads = (shelf: Shelf.t, ~who, language) => {
  let text = name => shelf.reads(key(~who, name, language))->Option.getOr("")
  {
    progress: Progress.reads(text("progress")),
    times: Times.reads(text("times")),
    scores: Scores.reads(text("scores")),
    length: Rounds.length,
    known: Known.reads(text("known")),
    letters: readsLetters(text("letters")),
  }
}

let keeps = (shelf: Shelf.t, ~who, language, learned) => {
  let keeps = (name, text) => shelf.keeps(key(~who, name, language), text)
  keeps("progress", Progress.writes(learned.progress))
  keeps("times", Times.writes(learned.times))
  if learned.length == Rounds.length {
    keeps("scores", Scores.writes(learned.scores))
  }
  keeps("known", Known.writes(learned.known))
  keeps("letters", writesLetters(learned.letters))
}

/** What the device learned with nobody signed in goes to this person, one time:
 the next person does not find it. */
let claims = (shelf: Shelf.t, ~who) =>
  languages->Array.forEach(language => {
    let olds =
      names
      ->Array.map(name => key(~who="", name, language))
      ->Array.filter(key => shelf.reads(key)->Option.getOr("") != "")
    if olds != [] {
      let all = joins(reads(shelf, ~who, language), reads(shelf, ~who="", language))
      keeps(shelf, ~who, language, all)

      // A browser can refuse to write. The old text goes only after its copy.
      if reads(shelf, ~who, language) == all {
        olds->Array.forEach(key => shelf.keeps(key, ""))
      }
    }
  })

// === In the Home

/** The row of the Home. The same learning always gives the same row. */
let row = (learned, ~me, ~language, ~revision): Row.t => {
  let known = learned.known->Dict.toArray
  known->Array.sort(((a, _), (b, _)) => String.compare(a, b))
  Progress({
    id: Row.progressId(me, language),
    place: Row.homeId(me),
    language,
    level: learned.progress.level,
    round: learned.progress.round,
    points: learned.progress.points,
    times: learned.times->Array.map(time => {...time, Times.run: None})->Times.writes,
    scores: Scores.writes(learned.scores),
    length: learned.length,
    known: known->Dict.fromArray->Known.writes,
    letters: writesLetters(learned.letters),
    revision,
  })
}

let fromRow = (row: Row.t) =>
  switch row {
  | Progress({level, round, points, times, scores, length, known, letters}) =>
    Some({
      progress: {level, round, points},
      times: Times.reads(times),
      scores: Scores.reads(scores),
      length,
      known: Known.reads(known),
      letters: readsLetters(letters),
    })
  | _ => None
  }

/** A row that waits meets a newer one of the gate: it has both now, and goes on
 from the newer one. */
let rebases = (waits: Row.t, ~onto: Row.t) =>
  switch (onto, fromRow(waits), fromRow(onto)) {
  | (Progress({place, language, revision}), Some(a), Some(b)) =>
    joins(a, b)->row(~me=Row.owner(place), ~language, ~revision)
  | _ => onto
  }
