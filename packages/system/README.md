# packages/system

`@xyflow/system` built from upstream source. `src/` is vendored byte for byte from the xyflow commit
pinned in `tests/playwright/UPSTREAM.json` (`pnpm sync:e2e` refreshes it, `pnpm sync:e2e:check`
verifies it), so the vendored Playwright specs run against the exact system code they were written
for. xyflow's main branch carries system fixes that are not on npm yet.

Workspace-only (`private`). `pnpm-workspace.yaml` overrides `@xyflow/system` with this package for
development and tests. The published `ember-xyflow` depends on `@xyflow/system` from npm.

The relative import in `tests/playwright/e2e/reconnect-edge.spec.ts`
(`../../../packages/system/src/utils/edges/general`) resolves here, as it does upstream.
