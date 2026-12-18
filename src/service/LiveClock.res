@scope("performance") @val external now: unit => float = "now"

let make = (): Clock.t => {
  now,
  after: (ms, run) => {
    let timer = setTimeout(run, ms)
    () => clearTimeout(timer)
  },
}
