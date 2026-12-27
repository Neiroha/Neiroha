import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtemp, readFile, readdir, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { pathToFileURL } from 'node:url';

import { ensureWebAsset } from '../tools/web_asset.mjs';

const data = 'local fixture';
const expected = createHash('sha256').update(data).digest('hex');
const url = new URL('https://fixture.invalid/test');

async function destination(t) {
  const folder = await mkdtemp(join(tmpdir(), 'neiroha-test-'));
  t.after(() => rm(folder, { recursive: true, force: true }));
  return pathToFileURL(join(folder, 'web', 'asset.otf'));
}

test('transient failure recovers, then the cache works offline', async t => {
  const output = await destination(t);
  let attempts = 0;
  await ensureWebAsset(output, url, expected, async () => {
    if (++attempts === 1) return new Response(null, { status: 503 });
    return new Response(data);
  });
  assert.equal(attempts, 2);
  assert.equal(await readFile(output, 'utf8'), data);
  await ensureWebAsset(output, url, expected, () => assert.fail('unexpected network request'));
});

test('invalid bytes do not overwrite the previous asset', async t => {
  const output = await destination(t);
  await ensureWebAsset(output, url, expected, async () => new Response(data));
  await writeFile(output, 'old');
  await assert.rejects(
    ensureWebAsset(output, url, expected, async () => new Response('corrupt')),
    /SHA-256 mismatch/,
  );
  assert.equal(await readFile(output, 'utf8'), 'old');
  await ensureWebAsset(output, url, expected, async () => new Response(data));
  assert.equal(await readFile(output, 'utf8'), data);
  assert.deepEqual(await readdir(new URL('.', output)), ['asset.otf']);
});

test('permanent HTTP errors are reported once', async t => {
  const output = await destination(t);
  let attempts = 0;
  await assert.rejects(ensureWebAsset(output, url, expected, async () => {
    attempts++;
    return new Response(null, { status: 404 });
  }), /HTTP 404/);
  assert.equal(attempts, 1);
});
