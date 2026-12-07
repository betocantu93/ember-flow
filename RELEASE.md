# Release process

Only `packages/ember-flow` is published; every other workspace package is private (including
`packages/system`, the vendored `@xyflow/system` build used for tests, which must never be published).

## How to release

1. Bump `version` in `packages/ember-flow/package.json` and push to `main`.
2. When CI passes on that commit, `.github/workflows/publish.yml` sees the version is not on npm yet,
   publishes it with provenance, and creates the `v<version>` tag and GitHub release (notes generated
   from the commits).

Pushes that don't change the version publish nothing. To retry a failed publish, run the Publish
workflow by hand (Actions → Publish → Run workflow).

## Auth

- First release: add an npm token as the `NPM_TOKEN` repository secret (Settings → Secrets and
  variables → Actions). Use a granular access token with read and write on packages; for a package
  that does not exist yet it has to cover all packages, so scope it down or delete it after.
- After that, configure [trusted publishing](https://docs.npmjs.com/trusted-publishers) on npmjs.com
  for `ember-xyflow` (this repository, workflow `publish.yml`) and delete the token: npm then trusts the
  workflow itself.
- GitHub Pages (docs): Settings → Pages → Source: GitHub Actions.

## Known gaps

- `@xyflow/system`: the published package depends on `@xyflow/system@^1.0.1` from npm. The tests run
  against the newer upstream source vendored in `packages/system` (pinned in
  `tests/playwright/UPSTREAM.json`), which includes two unreleased autopan fixes
  (`parent-extent-autopan.spec.ts`, and autopan stopping when the pointer comes back inside the
  pane). Every `@xyflow/system` export Ember Flow uses exists in 1.0.1, so the package works; those two
  fixes arrive when xyflow releases them. Bump the dependency range then.

## Checks

```sh
pnpm --filter ember-xyflow lint:publish   # build + publint
pnpm dlx @embroider/try apply ember-lts-6.8 --cwd packages/ember-flow   # try one Ember version locally
```

CI runs QUnit on every scenario in `packages/ember-flow/.try.mjs` (Ember 6.8 LTS, 6.12 LTS, latest,
beta, alpha) and the vendored xyflow Playwright suite on Chromium, Firefox and WebKit.
