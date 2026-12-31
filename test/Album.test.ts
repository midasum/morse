// All the drawings of a person in one ZIP file, opened by the `unzip` of the system.
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { expect, it } from 'vitest';
import * as Album from '../src/domain/feature/Album.res.mjs';

const at = new Date(2026, 11, 31, 14, 5).getTime();
const png = (text: string) => new Uint8Array([0x89, ...new TextEncoder().encode(text)]);

it('has a folder for each dialog, and no drawing takes the place of another', async () => {
  const files: Record<string, Uint8Array> = { a: png('a house'), b: png('a cat'), c: png('é') };
  const steps: number[] = [];
  const album = await Album.make(
    [
      { title: 'Élodie', name: 'Paul', at, drawing: 'a' },
      { title: 'Élodie', name: 'Paul', at, drawing: 'b' },
      { title: '../a/b: c?', name: '..', at, drawing: 'c' },
      { title: 'Élodie', name: 'Paul', at, drawing: 'lost' },
    ],
    async (drawing: string) => files[drawing],
    (done: number) => void steps.push(done),
  );
  expect([album.count, album.missing, steps]).toEqual([3, 1, [1, 2, 3, 4]]);
  const out = mkdtempSync(join(tmpdir(), 'morse-album-'));
  try {
    writeFileSync(join(out, 'all.zip'), Buffer.concat(album.parts));
    execFileSync('unzip', ['-tq', join(out, 'all.zip')]);
    // Python reads the names in UTF-8, on each system.
    const names = JSON.parse(execFileSync('python3', ['-Ic', 'import json,sys,zipfile;print(json.dumps(zipfile.ZipFile(sys.argv[1]).namelist()))', join(out, 'all.zip')], { encoding: 'utf8' }));
    expect(names).toEqual(['Élodie/2026-12-31 14h05 Paul.png', 'Élodie/2026-12-31 14h05 Paul 2.png', 'a b c/2026-12-31 14h05 Morse.png']);
    execFileSync('unzip', ['-q', join(out, 'all.zip'), 'a b c/*', '-d', out]);
    expect(new Uint8Array(readFileSync(join(out, names[2])))).toEqual(png('é'));
  } finally {
    rmSync(out, { recursive: true });
  }
});
