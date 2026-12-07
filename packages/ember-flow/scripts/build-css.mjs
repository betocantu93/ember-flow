/**
 * Builds dist-css/style.css and dist-css/base.css from src/styles with the same PostCSS pipeline as
 * xyflow's packages (tooling/postcss-config): `xy-flow__*` classes become `ember-flow__*`,
 * CSS variables stay `--xy-*`.
 *
 *   node scripts/build-css.mjs [--watch] [--minify]
 */
import { existsSync, mkdirSync, readFileSync, watch, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
import postcss from 'postcss';
import postcssImport from 'postcss-import';
import postcssNested from 'postcss-nested';
import postcssCombine from 'postcss-combine-duplicated-selectors';
import autoprefixer from 'autoprefixer';
import cssnano from 'cssnano';

// postcss-rename only ships a `require` export condition.
const postcssRename = createRequire(import.meta.url)('postcss-rename');

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const SRC = join(ROOT, 'src/styles');
// Not dist/: rollup's addon.clean() empties dist/ on every (watch) build.
const DIST = join(ROOT, 'dist-css');
const ENTRIES = ['style.css', 'base.css'];
const LIB = 'ember';

// @xyflow/system only exports `.`, so resolve its CSS sources from the package root on disk.
function packageRoot(name) {
  let dir = dirname(fileURLToPath(import.meta.resolve(name)));
  while (!existsSync(join(dir, 'package.json')) || JSON.parse(readFileSync(join(dir, 'package.json'), 'utf8')).name !== name) {
    const parent = dirname(dir);
    if (parent === dir) throw new Error(`Cannot find the package root of ${name}`);
    dir = parent;
  }
  return dir;
}
const systemRoot = packageRoot('@xyflow/system');
const resolve = (id, basedir) =>
  id.startsWith('@xyflow/system/') ? join(systemRoot, id.slice('@xyflow/system/'.length)) : join(basedir, id);

const args = new Set(process.argv.slice(2));
const minify = args.has('--minify') || process.env.NODE_ENV === 'production';

const processor = postcss([
  postcssImport({ resolve }),
  postcssNested,
  postcssCombine,
  postcssRename({ strategy: (className) => className.replace('xy', LIB) }),
  autoprefixer,
  ...(minify ? [cssnano] : []),
]);

async function build() {
  mkdirSync(DIST, { recursive: true });
  for (const entry of ENTRIES) {
    const from = join(SRC, entry);
    const result = await processor.process(readFileSync(from, 'utf8'), { from, to: join(DIST, entry) });
    writeFileSync(join(DIST, entry), result.css);
  }
  console.log(`css: built ${ENTRIES.map((e) => `dist-css/${e}`).join(', ')}`);
}

await build();
if (args.has('--watch')) {
  let timer;
  watch(SRC, { recursive: true }, () => {
    clearTimeout(timer);
    timer = setTimeout(() => build().catch((e) => console.error(e.message)), 50);
  });
}
