// The others find the person by their name, so the gate must have it. The gate
// makes a person with no name, because an email is private.

/** Write the name of the person. Nothing when the name is empty. */
let names = (~rows: Store.t, name) => {
  let name = name->String.trim
  if name != "" {
    rows.writes([Author({id: rows.me, name})])
  }
}
