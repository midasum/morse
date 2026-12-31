// radif types — morse — LmFwcNUy6+tHMPDkmMLHjA==
//
// Written by `radif types` from the model this app roots. Every run writes
// it again, so an edit by hand does not survive: change the model.

Radif.app([
  (
    "LmFwcOOL3QWTew6f8C8R2A==",
    "dialogue",
    [("LmFwcJdPv1N6RKZESUTllQ==", "persons", "relation", true)],
    ["Li4uLi7Tu2DJrwR3Tw6kIQ==", "Li4uLukzclM/MjsvEng6ow==", "Li4uLr/dUQaY7zzL8X8sZw=="],
  ),
  (
    "LmFwcO2HwFeoxp9YxAG+Qg==",
    "message",
    [
      ("LmFwcJJFJLALLGYxV9/oQw==", "alphabet", "text", false),
      ("LmFwcJIvXLjfodkdFDhbjQ==", "drawing", "bytes", false),
      ("LmFwcEunu6hc6ih9yOKkUA==", "marks", "custom", false),
    ],
    ["Li4uLi7Tu2DJrwR3Tw6kIQ==", "Li4uLukzclM/MjsvEng6ow==", "Li4uLr/dUQaY7zzL8X8sZw=="],
  ),
  (
    "LmFwcLz+YZ3XZ8r1dOQrrQ==",
    "progress",
    [
      ("LmFwcB7BommLm/TNJvreRw==", "known", "text", false),
      ("LmFwcPiPAwJQucu/8DEjfg==", "language", "text", false),
      ("LmFwcD8H53kt073ERmpF5w==", "length", "number", false),
      ("LmFwcE4vQLYmAh0Rg0w6cw==", "letters", "text", false),
      ("LmFwcGnURM0HAoBwVyKuJA==", "level", "number", false),
      ("LmFwcLanqtkN57C7gtWGzQ==", "points", "number", false),
      ("LmFwcAJBby4L+YuvVBinAA==", "round", "number", false),
      ("LmFwcH8/jloyFiGd1Zh67Q==", "scores", "text", false),
      ("LmFwcH9xLMNkLOSWPaNV9w==", "times", "text", false),
    ],
    ["Li4uLi7Tu2DJrwR3Tw6kIQ==", "Li4uLukzclM/MjsvEng6ow==", "Li4uLr/dUQaY7zzL8X8sZw=="],
  ),
  (
    "LmFwcG4zwNJHPazZdbd7UA==",
    "score",
    [
      ("LmFwcBwWKeTyNb/EkpQgag==", "language", "text", false),
      ("LmFwcOvRwFS7dNqp1uFUUQ==", "letters", "text", false),
      ("LmFwcJT6GTjyq0/tdbJwZQ==", "level", "number", false),
      ("LmFwcGaolD5PStLKVyveOA==", "points", "number", false),
    ],
    ["Li4uLi7Tu2DJrwR3Tw6kIQ==", "Li4uLukzclM/MjsvEng6ow==", "Li4uLr/dUQaY7zzL8X8sZw=="],
  ),
  (
    "LmFwcLML9jEs3roMB/8TfA==",
    "group",
    [],
    [
      "Li4uLi7Tu2DJrwR3Tw6kIQ==",
      "Li4uLukzclM/MjsvEng6ow==",
      "Li4uLr/dUQaY7zzL8X8sZw==",
      "Li4uLjTKDnZgiEL/Pn2SSg==",
    ],
  ),
])
Radif.teachPlaces(["LmFwcOOL3QWTew6f8C8R2A==", "LmFwcLML9jEs3roMB/8TfA=="])
Radif.teachIdentity(
  "LmFwcOOL3QWTew6f8C8R2A==",
  ["Li4uLoLFQ+KyJGHWBNgKZw==", "LmFwcJdPv1N6RKZESUTllQ=="],
)
Radif.teachIdentity(
  "LmFwcLz+YZ3XZ8r1dOQrrQ==",
  ["Li4uLoLFQ+KyJGHWBNgKZw==", "LmFwcPiPAwJQucu/8DEjfg=="],
)
Radif.teachIdentity(
  "LmFwcG4zwNJHPazZdbd7UA==",
  ["Li4uLoLFQ+KyJGHWBNgKZw==", "Li4uLu5wrrFOT7vImJU0iA==", "LmFwcBwWKeTyNb/EkpQgag=="],
)

module Dialogue = {
  type part = {
    mutable persons: array<Radif.id>,
  }

  type t = {
    entity: Radif.Root.Entity.t,
    mutable dialogue: part,
    _rest: Radif.rest,
  }

  let klass: Radif.klass<t, [< #dialogue]> = Radif.klass("dialogue.class")
  let all = Radif.all(klass)
  let one = Radif.one(klass)
  let parent = Radif.parent(klass)
  let place = Radif.place(klass)
  let persons: Radif.rel<[> #dialogue], [#record]> = Radif.rel(
    "dialogue.class",
    Radif.list("dialogue.persons"),
  )
  let from = Radif.from(klass)
  external record: t => Radif.record = "%identity"

  let make = (context, ~under, ~dialogue): t => {
    let record = {
      entity: Radif.entity(context, klass, ~under),
      dialogue,
      _rest: Radif.rest(),
    }
    Radif.identified(context, record)
  }
}

module Message = {
  type part = {
    mutable alphabet: string,
    mutable drawing?: Radif.bytes,
    mutable marks: Radif.custom,
  }

  type t = {
    entity: Radif.Root.Entity.t,
    mutable message: part,
    _rest: Radif.rest,
  }

  let klass: Radif.klass<t, [< #message]> = Radif.klass("message.class")
  let alphabet: Radif.field<string, Radif.direct, [> #message]> = Radif.text("message.alphabet")
  let drawing: Radif.field<Radif.bytes, Radif.direct, [> #message]> = Radif.bytes("message.drawing")
  let marks: Radif.field<Radif.custom, Radif.direct, [> #message]> = Radif.custom("message.marks")
  let all = Radif.all(klass)
  let one = Radif.one(klass)
  let parent = Radif.parent(klass)
  let place = Radif.place(klass)
  let from = Radif.from(klass)
  external record: t => Radif.record = "%identity"

  let make = (context, ~under, ~message): t => {
    entity: Radif.entity(context, klass, ~under),
    message,
    _rest: Radif.rest(),
  }
}

module Progress = {
  type part = {
    mutable known?: string,
    mutable language: string,
    mutable length?: float,
    mutable letters?: string,
    mutable level?: float,
    mutable points?: float,
    mutable round?: float,
    mutable scores?: string,
    mutable times?: string,
  }

  type t = {
    entity: Radif.Root.Entity.t,
    mutable progress: part,
    _rest: Radif.rest,
  }

  let klass: Radif.klass<t, [< #progress]> = Radif.klass("progress.class")
  let known: Radif.field<string, Radif.direct, [> #progress]> = Radif.text("progress.known")
  let language: Radif.field<string, Radif.direct, [> #progress]> = Radif.text("progress.language")
  let length: Radif.field<float, Radif.direct, [> #progress]> = Radif.number("progress.length")
  let letters: Radif.field<string, Radif.direct, [> #progress]> = Radif.text("progress.letters")
  let level: Radif.field<float, Radif.direct, [> #progress]> = Radif.number("progress.level")
  let points: Radif.field<float, Radif.direct, [> #progress]> = Radif.number("progress.points")
  let round: Radif.field<float, Radif.direct, [> #progress]> = Radif.number("progress.round")
  let scores: Radif.field<string, Radif.direct, [> #progress]> = Radif.text("progress.scores")
  let times: Radif.field<string, Radif.direct, [> #progress]> = Radif.text("progress.times")
  let all = Radif.all(klass)
  let one = Radif.one(klass)
  let parent = Radif.parent(klass)
  let place = Radif.place(klass)
  let from = Radif.from(klass)
  external record: t => Radif.record = "%identity"

  let make = (context, ~under, ~progress): t => {
    let record = {
      entity: Radif.entity(context, klass, ~under),
      progress,
      _rest: Radif.rest(),
    }
    Radif.identified(context, record)
  }
}

module Score = {
  type part = {
    mutable language: string,
    mutable letters?: string,
    mutable level?: float,
    mutable points?: float,
  }

  type t = {
    entity: Radif.Root.Entity.t,
    mutable score: part,
    _rest: Radif.rest,
  }

  let klass: Radif.klass<t, [< #score]> = Radif.klass("score.class")
  let language: Radif.field<string, Radif.direct, [> #score]> = Radif.text("score.language")
  let letters: Radif.field<string, Radif.direct, [> #score]> = Radif.text("score.letters")
  let level: Radif.field<float, Radif.direct, [> #score]> = Radif.number("score.level")
  let points: Radif.field<float, Radif.direct, [> #score]> = Radif.number("score.points")
  let all = Radif.all(klass)
  let one = Radif.one(klass)
  let parent = Radif.parent(klass)
  let place = Radif.place(klass)
  let from = Radif.from(klass)
  external record: t => Radif.record = "%identity"

  let make = (context, ~under, ~score): t => {
    let record = {
      entity: Radif.entity(context, klass, ~under),
      score,
      _rest: Radif.rest(),
    }
    Radif.identified(context, record)
  }
}

module Group = {
  type t = {
    entity: Radif.Root.Entity.t,
    mutable titled: Radif.Root.Titled.t,
    _rest: Radif.rest,
  }

  let klass: Radif.klass<t, [< #group | #titled]> = Radif.klass("group.class")
  let all = Radif.all(klass)
  let one = Radif.one(klass)
  let parent = Radif.parent(klass)
  let place = Radif.place(klass)
  let from = Radif.from(klass)
  external record: t => Radif.record = "%identity"

  let make = (context, ~under, ~titled): t => {
    entity: Radif.entity(context, klass, ~under),
    titled,
    _rest: Radif.rest(),
  }
}
