// Only the Web build packages these files.
import './prepare_web_sqlite.mjs';
import { ensureWebAsset } from './web_asset.mjs';

// Official language-specific subset. Ship the upstream OFL with every copy.
// https://github.com/notofonts/noto-cjk/releases/tag/Sans2.004
const base = 'https://raw.githubusercontent.com/notofonts/noto-cjk/Sans2.004/';
const directory = new URL('../../web/fonts/', import.meta.url);

const files = [
  ['NotoSansSC-OFL.txt', 'LICENSE', '6a73f9541c2de74158c0e7cf6b0a58ef774f5a780bf191f2d7ec9cc53efe2bf2'],
  ['NotoSansSC-Regular.otf', 'Sans/SubsetOTF/SC/NotoSansSC-Regular.otf', 'faa6c9df652116dde789d351359f3d7e5d2285a2b2a1f04a2d7244df706d5ea9'],
];

for (const [name, path, expected] of files) {
  await ensureWebAsset(new URL(name, directory), new URL(path, base), expected);
}
