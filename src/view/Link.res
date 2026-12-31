// The secret of an invitation link. The app takes it out of the address at once,
// so it is not in the history, nor in a copy of the address. The tab keeps it: a
// telephone can unload the page while the person reads the code in their mail.

@scope("sessionStorage") @val @return(nullable)
external getItem: string => option<string> = "getItem"
@scope("sessionStorage") @val external setItem: (string, string) => unit = "setItem"
@scope("sessionStorage") @val external removeItem: string => unit = "removeItem"
@scope("location") @val external hash: string = "hash"
let hides: unit => unit = %raw(`() => history.replaceState(history.state, "", "#with")`)

let key = "link"
let start = "with/"

// A browser can refuse its storage: then the link lives as long as the page.
let held = ref(None)

let keeps = link => {
  held := Some(link)
  try setItem(key, link) catch {
  | _ => ()
  }
}

let kept = () =>
  switch held.contents {
  | Some(_) as link => link
  | None =>
    try getItem(key) catch {
    | _ => None
    }
  }

/** The link is used, or radif refused it. */
let forgets = () => {
  held := None
  try removeItem(key) catch {
  | _ => ()
  }
}

/** The place of the app in its address, after "#", with the link that the tab
 keeps. */
let address = () => {
  let at = hash->String.replace("#", "")
  if at->String.startsWith(start) && at != start {
    keeps(at->String.slice(~start=start->String.length))
    hides()
    at
  } else if at == "with" {
    kept()->Option.mapOr(at, link => start ++ link)
  } else {
    at
  }
}
