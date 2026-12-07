#!/usr/bin/env node
/**
 * Vendors, byte for byte and at one pinned commit:
 *   - xyflow's framework-agnostic Playwright suite (tests/playwright)
 *   - the @xyflow/system source the suite was written against (packages/system/src), because the
 *     specs on xyflow's main branch exercise system fixes that are not released to npm yet.
 * The vendored files are never edited by hand.
 *
 *   node scripts/sync-xyflow-tests.mjs                 # re-vendor at the pinned commit
 *   node scripts/sync-xyflow-tests.mjs --ref <sha|main> # move the pin
 *   node scripts/sync-xyflow-tests.mjs --source <dir>   # use a local xyflow checkout instead of fetching
 *   node scripts/sync-xyflow-tests.mjs --check          # fail if a vendored file was edited (CI)
 */
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const MANIFEST = join(ROOT, 'tests/playwright/UPSTREAM.json');
const REPO = 'https://github.com/xyflow/xyflow.git';

/** What we vendor, as paths relative to the repo root (the same paths upstream and here). */
const VENDORED_DIRS = ['tests/playwright/e2e', 'packages/system/src'];
const VENDORED_FILES = ['tests/playwright/playwright.shared.config.ts'];
/** Upstream files whose diff is the porting to-do list when the pin moves. */
const WATCH_PATHS = ['examples/vue/src/generic-tests', 'examples/vue/router.ts', 'packages/vue/src'];

const { values: args } = parseArgs({
  options: {
    ref: { type: 'string' },
    source: { type: 'string' },
    check: { type: 'boolean', default: false },
  },
});

const sha256 = (file) => createHash('sha256').update(readFileSync(file)).digest('hex');

function walk(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const full = join(dir, entry.name);
    return entry.isDirectory() ? walk(full) : [full];
  });
}

function vendoredFiles(base) {
  return [
    ...VENDORED_DIRS.flatMap((d) => walk(join(base, d))),
    ...VENDORED_FILES.map((f) => join(base, f)),
  ]
    .map((f) => relative(base, f))
    .sort();
}

const git = (cwd, ...a) => execFileSync('git', a, { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'] }).trim();

const manifest = existsSync(MANIFEST) ? JSON.parse(readFileSync(MANIFEST, 'utf8')) : null;

if (args.check) {
  if (!manifest) throw new Error('tests/playwright/UPSTREAM.json is missing: run the sync first.');
  const problems = [];
  for (const [file, hash] of Object.entries(manifest.files)) {
    const full = join(ROOT, file);
    if (!existsSync(full)) problems.push(`missing:  ${file}`);
    else if (sha256(full) !== hash) problems.push(`modified: ${file}`);
  }
  const extra = vendoredFiles(ROOT).filter((f) => !(f in manifest.files));
  problems.push(...extra.map((f) => `added:    ${f}`));
  if (problems.length) {
    console.error(`Vendored xyflow specs differ from ${manifest.commit}:\n  ${problems.join('\n  ')}`);
    console.error('Vendored files are verbatim. Change them upstream, then run `pnpm sync:e2e --ref <sha>`.');
    process.exit(1);
  }
  console.log(`OK: ${Object.keys(manifest.files).length} vendored files match xyflow@${manifest.commit.slice(0, 7)}`);
  process.exit(0);
}

const ref = args.ref ?? manifest?.commit ?? 'main';
let checkout = args.source;
let cleanup = () => {};
if (!checkout) {
  checkout = mkdtempSync(join(tmpdir(), 'xyflow-'));
  cleanup = () => rmSync(checkout, { recursive: true, force: true });
  git(checkout, 'init', '-q');
  git(checkout, 'remote', 'add', 'origin', REPO);
  git(checkout, 'fetch', '-q', '--depth', '2', 'origin', ref);
  git(checkout, 'checkout', '-q', 'FETCH_HEAD');
}

try {
  const commit = git(checkout, 'rev-parse', 'HEAD');
  const date = git(checkout, 'show', '-s', '--format=%cI', 'HEAD');
  for (const d of VENDORED_DIRS) {
    rmSync(join(ROOT, d), { recursive: true, force: true });
    mkdirSync(dirname(join(ROOT, d)), { recursive: true });
    cpSync(join(checkout, d), join(ROOT, d), { recursive: true });
  }
  for (const f of VENDORED_FILES) cpSync(join(checkout, f), join(ROOT, f));

  const files = Object.fromEntries(vendoredFiles(ROOT).map((f) => [f, sha256(join(ROOT, f))]));
  writeFileSync(MANIFEST, JSON.stringify({ repo: REPO, commit, date, files }, null, 2) + '\n');
  console.log(`Vendored ${Object.keys(files).length} files from xyflow@${commit.slice(0, 7)} (${date}).`);

  if (manifest && manifest.commit !== commit) {
    console.log(`\nPorting to-do: upstream changes in watched paths ${manifest.commit.slice(0, 7)}..${commit.slice(0, 7)}`);
    try {
      git(checkout, 'fetch', '-q', '--depth', '200', 'origin', commit);
      console.log(git(checkout, 'diff', '--stat', manifest.commit, commit, '--', ...WATCH_PATHS) || '  (none)');
    } catch {
      console.log('  (could not diff: old pin not reachable in shallow history; diff on GitHub instead)');
    }
  }
} finally {
  cleanup();
}
