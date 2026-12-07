# Ember Flow

Node-based UIs for Ember: a port of [xyflow](https://github.com/xyflow/xyflow) (React Flow / Svelte Flow / Vue Flow) built on the framework-agnostic `@xyflow/system` core.

> **Status: pre-release.** Pan/zoom, viewport, nodes, handles and edges render (milestone M1 of [DESIGN.md](./DESIGN.md)). Dragging, selection, connections and plugins are next.

## The 1:1 test suite

xyflow's framework-agnostic Playwright specs are vendored byte-for-byte in [`tests/playwright/e2e`](./tests/playwright/e2e) (pinned in `UPSTREAM.json`) and run against Ember with `FRAMEWORK=ember`. CI fails if a vendored file is edited; parity is reached by changing Ember Flow, never the tests.

| Milestone | Chromium | Firefox | WebKit |
| --- | --- | --- | --- |
| M1 | 30 ✓ · 56 to go | 29 ✓ · 54 to go | 29 ✓ · 54 to go |

92 specs per browser; the rest are skipped upstream for that browser.

## Layout

| Path | What |
| --- | --- |
| `packages/ember-flow` | The v2 addon (`ember-flow` on npm) |
| `examples/ember` | Vite app serving the `generic-tests` routes the specs drive |
| `tests/playwright` | Vendored upstream specs + Ember Playwright config |
| `docs` | VitePress docs with live Ember demos mounted via `renderComponent` |
| `scripts/sync-xyflow-tests.mjs` | Re-vendor specs at a new upstream ref (`--check` verifies) |

## Develop

```sh
pnpm install
pnpm build            # addon + CSS
pnpm test             # QUnit
pnpm test:e2e         # vendored Playwright suite (starts the examples app on :4200)
pnpm docs:dev         # docs site with live demos (after pnpm build)
```

Requires Node 22+ and pnpm 10.

## License

MIT. Ember Flow builds on xyflow (MIT, © webkid GmbH).
