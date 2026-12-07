# Release process

Only `packages/ember-flow` is published; every other workspace package is private (including
`packages/system`, the vendored `@xyflow/system` build used for tests, which must never be published).

## How to release

1. Bump `version` in `packages/ember-flow/package.json` and push to `main`.
2. When CI passes on that commit, `.github/workflows/publish.yml` sees the version is not on npm yet,
   stages it on npm with provenance, and creates the `v<version>` tag and GitHub release (notes
   generated from the commits).
3. Approve the staged version: npmjs.com → Staged Packages → Approve, or from a terminal
   `npm stage list ember-xyflow` then `npm stage approve <stage-id>` (asks for 2FA). Until then
   `latest` stays on the previous version. A push that reaches main before you approve fails the
   Publish job (that version is already staged); approve and it settles.

Pushes that don't change the version publish nothing. To retry a failed publish, run the Publish
workflow by hand (Actions → Publish → Run workflow).

## Auth

npm trusted publishing (OIDC), no token. The trusted publisher on npmjs.com for `ember-xyflow` names
this repository, the `publish.yml` workflow and the `release` GitHub environment (the job declares
`environment: release`; both must match). Its permission is stage publish, so the workflow runs `npm stage publish`
(a plain `npm publish` is refused) and the version goes public only after a maintainer approves it.

GitHub Pages (docs): Settings → Pages → Source: GitHub Actions.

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
