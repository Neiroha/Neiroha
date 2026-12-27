import { createHash, randomUUID } from 'node:crypto';
import { mkdir, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { setTimeout as delay } from 'node:timers/promises';

const digest = bytes => createHash('sha256').update(bytes).digest('hex');

async function download(url, name, request) {
  for (let attempt = 0; ; attempt++) {
    try {
      const response = await request(url, { signal: AbortSignal.timeout(90_000) });
      if (response.ok) return Buffer.from(await response.arrayBuffer());
      await response.body?.cancel();
      const status = response.status;
      const error = new Error(`Cannot prepare ${name} (HTTP ${status}).`);
      if (status < 500 && status !== 408 && status !== 429) throw error;
      if (attempt >= 2) throw error;
    } catch (error) {
      // fetch reports connection problems as TypeError, abort timeouts as DOMException.
      if (attempt >= 2 || !(error instanceof TypeError || error.name === 'TimeoutError')) throw error;
    }
    await delay(350 * 2 ** attempt);
  }
}

// Reuse a verified file without network access. A failed transfer or a
// checksum mismatch must never leave a partial file for the next Web build.
export async function ensureWebAsset(output, source, expected, request = fetch) {
  const existing = await readFile(output).catch(error => {
    if (error.code !== 'ENOENT') throw error;
    return null;
  });
  if (existing && digest(existing) === expected) return;
  const name = output.pathname.split('/').pop();
  const bytes = await download(source, name, request);
  if (digest(bytes) !== expected) throw new Error(`SHA-256 mismatch for ${name}.`);
  await mkdir(new URL('.', output), { recursive: true });
  const temp = new URL(`.${name}.${randomUUID()}.tmp`, output);
  try {
    await writeFile(temp, bytes, { flag: 'wx' });
    await rename(temp, output);
  } finally {
    await rm(temp, { force: true });
  }
}
