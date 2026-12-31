// A ZIP archive with no compression: the images and the pen files are already
// small. One archive has at most 65535 files and 4 GB.

const table = Uint32Array.from({ length: 256 }, (_, n) => {
  for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1;
  return n;
});
const crc = bytes => {
  let c = -1;
  for (const byte of bytes) c = table[(c ^ byte) & 255] ^ (c >>> 8);
  return ~c >>> 0;
};

/** Numbers of 2 or 4 bytes, the low byte first. */
const packs = (...fields) => {
  const view = new DataView(new ArrayBuffer(fields.reduce((sum, [size]) => sum + size, 0)));
  let at = 0;
  for (const [size, value] of fields) {
    if (size === 2) view.setUint16(at, value, true);
    else view.setUint32(at, value, true);
    at += size;
  }
  return new Uint8Array(view.buffer);
};

/** The parts of the archive, in order. `at` is the time of a file, in ms. */
export const zip = files => {
  const parts = [];
  const list = [];
  let offset = 0;
  const adds = (to, ...bytes) => to.push(...bytes);
  for (const { name, bytes, at } of files) {
    const path = new TextEncoder().encode(name);
    const date = new Date(at);
    const same = [
      [2, 20], // The version that reads it.
      [2, 0x800], // The names are in UTF-8.
      [2, 0],
      [2, (date.getHours() << 11) | (date.getMinutes() << 5) | (date.getSeconds() >> 1)],
      [2, ((Math.max(1980, date.getFullYear()) - 1980) << 9) | ((date.getMonth() + 1) << 5) | date.getDate()],
      [4, crc(bytes)],
      [4, bytes.length],
      [4, bytes.length],
      [2, path.length],
      [2, 0],
    ];
    adds(list, packs([4, 0x02014b50], [2, 20], ...same, [2, 0], [2, 0], [2, 0], [4, 0], [4, offset]), path);
    adds(parts, packs([4, 0x04034b50], ...same), path, bytes);
    offset += 30 + path.length + bytes.length;
  }
  const size = list.reduce((sum, part) => sum + part.length, 0);
  const count = files.length;
  return [...parts, ...list, packs([4, 0x06054b50], [2, 0], [2, 0], [2, count], [2, count], [4, size], [4, offset], [2, 0])];
};
