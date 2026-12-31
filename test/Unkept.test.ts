// A write that the browser did not keep: each page hears it.
import { expect, it, vi } from 'vitest';
import * as Unkept from '../src/service/Unkept.res.mjs';

it('tells the pages that a write was not kept', async () => {
  const run = vi.fn();
  const stops = Unkept.hears(run);
  Unkept.says();
  await vi.waitFor(() => expect(run).toHaveBeenCalledTimes(1));
  stops();
});
