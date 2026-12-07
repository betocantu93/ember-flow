// Not a workspace package. `tests/playwright/e2e/reconnect-edge.spec.ts` is vendored verbatim from
// xyflow and imports this path relative to the xyflow repo root; re-exporting from the published
// `@xyflow/system` lets it run unchanged against the exact version Ember Flow ships.
export * from '@xyflow/system';
