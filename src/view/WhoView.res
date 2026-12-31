// The sign-in: an email, then the code that radif sends to it. Then the name of
// the person, one time.

open Ui

/** One field and its button, low on the screen. */
module Asks = {
  @react.component
  let make = (
    ~title,
    ~name,
    ~label,
    ~placeholder=label,
    ~action,
    ~problem=?,
    ~type_="text",
    ~inputMode="text",
    ~autoComplete="off",
    ~maxLength=100,
    ~busy=false,
    ~onAnswer,
    ~children=React.null,
  ) => {
    let (value, types) = React.useState(() => "")
    Live.useWork(value != "")
    <form
      className="flex min-h-0 flex-1 flex-col"
      onSubmit={event => {
        event->ReactEvent.Form.preventDefault
        let value = value->String.trim
        if value != "" && !busy {
          onAnswer(value)
        }
      }}
    >
      <main className="flex min-h-0 flex-1 flex-col justify-end gap-3 px-4 pt-8 pb-8">
        // A browser proposes what it knows from the name, the id and the label.
        <label htmlFor=name className="px-1 font-title text-2xl font-semibold">
          {React.string(title)}
        </label>
        {switch problem {
        | Some(problem) => <p role="alert" className="px-1 text-lg"> {React.string(problem)} </p>
        | None => React.null
        }}
        <input
          autoFocus=true
          id=name
          name
          ariaLabel=label
          placeholder
          type_
          inputMode
          autoComplete
          maxLength
          className="h-16 rounded-btn border-2 border-sign bg-card px-6 text-2xl outline-none select-text"
          value
          onChange={event => {
            let value: string = (event->ReactEvent.Form.target)["value"]
            types(_ => value)
          }}
        />
        <Wide onClick={() => ()}> {React.string(busy ? "Wait" : action)} </Wide>
        children
      </main>
    </form>
  }
}

let says = (refusal: Radif.refusal) => Radif.Refusal.text(refusal.reason)

/** `link` is an invitation: it lets a new person in. */
module SignIn = {
  @react.component
  let make = (~link=?) => {
    let (email, knows) = React.useState(() => None)
    // The person can be in their mail, for the code.
    Live.useWork(email != None)
    let (problem, fails) = React.useState(() => None)
    let (busy, waits) = React.useState(() => false)
    let runs = async (run, done) => {
      waits(_ => true)
      fails(_ => None)
      switch await run() {
      | Ok() => done()
      | Error(refusal) => fails(_ => Some(says(refusal)))
      }
      waits(_ => false)
    }
    switch email {
    | None =>
      <Asks
        key="email"
        title="What is your email?"
        name="email"
        label="Your email"
        placeholder="your@email"
        action="Send me a code"
        type_="email"
        inputMode="email"
        autoComplete="email"
        ?problem
        busy
        onAnswer={email =>
          runs(() => Live.radif.askCode(~email, ~link?), () => knows(_ => Some(email)))->ignore}
      />
    | Some(email) =>
      <Asks
        key="code"
        title={`The code is in a mail to ${email}`}
        name="code"
        label="The code"
        action="Sign in"
        inputMode="numeric"
        autoComplete="one-time-code"
        ?problem
        busy
        onAnswer={code => runs(() => Live.radif.signIn(~email, ~code, ~link?), () => ())->ignore}
      >
        <button
          type_="button"
          onClick={_ => {
            fails(_ => None)
            knows(_ => None)
          }}
          className="h-14 text-lg text-muted"
        >
          {React.string("Another email")}
        </button>
      </Asks>
    }
  }
}

/** The others see this name, and never the email. */
module Name = {
  @react.component
  let make = (~rows) =>
    <Asks
      title="What is your name?"
      name="nickname"
      label="Your name"
      placeholder="Some Name"
      action="Start"
      autoComplete="nickname"
      maxLength=40
      onAnswer={name => Naming.names(~rows, name)}
    />
}

@react.component
let make = TiliaReact.leaf((~link=?) =>
  switch Live.radif.state.value {
  | Opening => React.null
  | OldFormat | Reload =>
    <main className="flex flex-1 flex-col justify-end gap-8 px-4 pb-8">
      <p className="text-center text-xl text-muted">
        {React.string("There is a new version of morse.")}
      </p>
      <Wide onClick=Live.reloads> {React.string("Load the new version")} </Wide>
    </main>
  | SignedOut | SignedIn(_) | SessionEnded(_) => <SignIn ?link />
  }
)
