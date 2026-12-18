@scope(("window", "localStorage")) @val @return(nullable)
external getItem: string => option<string> = "getItem"
@scope(("window", "localStorage")) @val external setItem: (string, string) => unit = "setItem"

// A browser can refuse its storage: what it would keep goes with the page.
let make = (): Shelf.t => {
  reads: key =>
    try getItem(key) catch {
    | _ => None
    },
  keeps: (key, text) =>
    try setItem(key, text) catch {
    | _ => ()
    },
}
