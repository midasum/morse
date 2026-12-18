/** What the device keeps: a text for a key. */
type t = {
  reads: string => option<string>,
  keeps: (string, string) => unit,
}
