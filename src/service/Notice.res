// A message of the maker to each person, for example before a shutdown. It is a
// file beside the app, and not in the app: `pnpm notice` changes it with no new
// version. The service worker does not keep it.

type t = {text: string, date: option<string>}

/** What the file says. None: nothing to say, or a file with no meaning. */
let reads = (json: JSON.t) =>
  switch json {
  | Object(fields) =>
    switch fields->Dict.get("text") {
    | Some(String(text)) if text->String.trim != "" =>
      let date = switch fields->Dict.get("date") {
      | Some(String(date)) if /^\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/->RegExp.test(date) => Some(date)
      | _ => None
      }
      Some({text, date})
    | _ => None
    }
  | _ => None
  }

let fetches: unit => promise<JSON.t> = %raw(`async () => {
  const answer = await fetch(import.meta.env.BASE_URL + "notice.json", { cache: "no-store" });
  if (!answer.ok) throw new Error("no notice");
  return answer.json();
}`)

/** None too when nobody knows: with no network, or in the work on the app. */
let asks = async () =>
  switch await fetches() {
  | json => Ok(reads(json))
  | exception _ => Error()
  }

/** The date in the language of the person: "1 June 2027". */
let day: string => string = %raw(`date =>
  new Date(date + "T12:00").toLocaleDateString([], { day: "numeric", month: "long", year: "numeric" })`)
