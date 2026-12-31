/** Give a file to the person. The telephone shows its own list: messages, photos
 and others. A browser with no list downloads the file. */
let file: (Store.image, string) => promise<unit> = %raw(`async (blob, name) => {
  const file = new File([blob], name, { type: blob.type });
  if (navigator.canShare?.({ files: [file] })) {
    // A browser can refuse after a wait for the image: then it downloads.
    const shared = await navigator.share({ files: [file] }).then(
      () => true,
      error => error.name === "AbortError",
    );
    if (shared) return;
  }
  const link = document.createElement("a");
  link.href = URL.createObjectURL(file);
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
}`)
