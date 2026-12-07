# packages/system (shim)

Not a workspace package. It only exists so that a relative import in the vendored
`tests/playwright/e2e/reconnect-edge.spec.ts` (`../../../packages/system/src/utils/edges/general`)
resolves without editing the spec. It re-exports the published `@xyflow/system`.
