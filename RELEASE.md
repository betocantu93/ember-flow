# Release process

Releases use [release-plan](https://github.com/embroider-build/release-plan). Only `packages/ember-flow`
is published; every other workspace package is private (including `packages/system`, the vendored
`@xyflow/system` build used for tests, which must never be published).

## How it works

1. Work lands through pull requests labeled with one of `breaking`, `enhancement`, `bug`,
   `documentation` or `internal`. The label decides the version bump and the CHANGELOG section.
   Commits pushed straight to `main` without a PR are not picked up.
2. On each push to `main`, `.github/workflows/plan-release.yml` opens or updates a
   **Prepare Release** PR with the version bump and CHANGELOG entry.
3. Merging that PR runs `.github/workflows/publish.yml`, which publishes to npm with provenance and
   creates the GitHub release.

## One-time setup

- npm: create the `ember-flow` package and configure
  [trusted publishing](https://docs.npmjs.com/trusted-publishers) for this repository and the
  `publish.yml` workflow (no npm token needed).
- GitHub: in Settings → Actions → General → Workflow permissions, check **Allow GitHub Actions to
  create and approve pull requests**. Without it Plan Release fails at "Create Prepare Release PR".
- Baseline tag: release-plan's changelog starts from the last git tag, so the repo needs one before
  the first release. `v0.0.0` marks the start; release-plan creates the tags after that.
- The root `package.json` needs `repository`: release-plan reads the repo from it, not from the
  published package.
- GitHub Pages (docs): Settings → Pages → Source: GitHub Actions.

## Before the first release

- `@xyflow/system`: the published package depends on `@xyflow/system@^1.0.1` from npm. The tests run
  against the newer upstream source vendored in `packages/system` (pinned in
  `tests/playwright/UPSTREAM.json`), which includes two unreleased autopan fixes
  (`parent-extent-autopan.spec.ts`, and autopan stopping when the pointer comes back inside the
  pane). Every `@xyflow/system` export Ember Flow uses exists in 1.0.1, so the package works; those two
  fixes arrive when xyflow releases them. Bump the dependency range then.
- Name: DESIGN.md open question 1 (`ember-flow` vs asking xyflow for `@xyflow/ember`).

## Checks

```sh
pnpm --filter ember-flow lint:publish   # build + publint
pnpm dlx @embroider/try apply ember-lts-6.8 --cwd packages/ember-flow   # try one Ember version locally
```

CI runs QUnit on every scenario in `packages/ember-flow/.try.mjs` (Ember 6.8 LTS, 6.12 LTS, latest,
beta, alpha) and the vendored xyflow Playwright suite on Chromium, Firefox and WebKit.
