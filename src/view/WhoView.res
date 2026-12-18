// The first screen: the name of the person. The fake radif asks no password.

open Ui

@react.component
let make = () => {
  let (known, _) = React.useState(Live.persons)
  let (name, types) = React.useState(() => Live.other->Option.getOr(""))
  let name = name->String.trim
  <form
    className="flex min-h-0 flex-1 flex-col"
    onSubmit={event => {
      event->ReactEvent.Form.preventDefault
      if name != "" {
        Live.enters(Live.mints(), name)
      }
    }}
  >
    <header className="shrink-0 px-5 pt-8 pb-4">
      <h1 className="font-title text-2xl font-semibold"> {React.string("Who are you?")} </h1>
    </header>
    <main className="flex min-h-0 flex-1 flex-col gap-2 overflow-y-auto px-4 before:mt-auto">
      {known
      ->Array.map(({Live.id: id, name}) =>
        <button
          key=id
          type_="button"
          onClick={_ => Live.enters(id, name)}
          className="min-h-16 shrink-0 rounded-box border-2 border-soft bg-card px-5 text-left text-2xl"
        >
          {React.string(name)}
        </button>
      )
      ->React.array}
    </main>
    <div className="flex shrink-0 flex-col gap-3 px-4 pt-4 pb-8">
      <input
        ariaLabel="Your name"
        placeholder="A new name"
        maxLength=40
        autoComplete="off"
        className="h-16 rounded-btn border-2 border-sign bg-card px-6 text-2xl outline-none select-text"
        defaultValue=name
        onChange={event => {
          let value: string = (event->ReactEvent.Form.target)["value"]
          types(_ => value)
        }}
      />
      <Wide onClick={() => ()}> {React.string("Start")} </Wide>
    </div>
  </form>
}
