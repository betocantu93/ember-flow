# Testing

Ember Flow is tested against **xyflow's own end-to-end suite**, unmodified. The same Playwright specs that check React Flow, Svelte Flow and Vue Flow run against Ember Flow, so "behaves like React Flow" is something CI checks, not a claim.

## The vendored suite

xyflow's framework-agnostic specs live in its `tests/playwright`. Every spec selects elements by `` `.${FRAMEWORK}-flow__node` `` and so on, and starts the example app with `` pnpm --filter=${framework}-examples run dev ``. With `FRAMEWORK=ember` they target Ember Flow, whose class names are `ember-flow__*` for exactly this reason.

| Path | What |
| --- | --- |
| `tests/playwright/e2e/` | upstream specs, copied byte for byte, **never edited** |
| `tests/playwright/playwright.shared.config.ts` | upstream config, copied byte for byte |
| `tests/playwright/UPSTREAM.json` | the pinned xyflow commit and a SHA-256 per vendored file |
| `tests/playwright/playwright.ember.config.ts` | ours: the shared config on port 4200, plus local-only tweaks |
| `scripts/sync-xyflow-tests.mjs` | re-vendors the files and rewrites `UPSTREAM.json` |
| `examples/ember` (package `ember-examples`) | the app the specs drive: `/tests/generic/*` routes and `/examples/*` pages |
| `packages/system/src/utils/edges/general.ts` | a one-line re-export of `@xyflow/system`, so a relative import in `reconnect-edge.spec.ts` resolves without editing it |

The rule: **parity is reached by changing Ember Flow, never the tests.** If a spec needs changing, the change goes to xyflow upstream and comes back with the next sync.

## Keeping it verbatim

```sh
pnpm sync:e2e:check   # node scripts/sync-xyflow-tests.mjs --check
```

recomputes every hash in `UPSTREAM.json` and fails if a vendored file was modified, deleted or added. It runs in CI's lint job (and in `pnpm lint`).

To move to a newer upstream commit:

```sh
pnpm sync:e2e -- --ref <sha|main>      # fetch xyflow at that ref and re-vendor
pnpm sync:e2e -- --source ../xyflow     # or copy from a local checkout
```

After moving the pin, the script prints the upstream diff of `examples/vue/src/generic-tests`, `examples/vue/router.ts` and `packages/system/src/styles` between the old and new commit: the porting to-do list for `examples/ember` and the CSS.

## The harness

The specs open routes like `/tests/generic/pane/general`. In `examples/ember`, each route maps to a config file, `app/generic-tests/<dir>/<name>.ts`, ported from xyflow's Vue examples as plain data (`flowProps` with nodes, edges and options). One harness component renders any config:

```gts
<EmberFlow
  @id="1"
  @nodes={{this.nodes}}
  @edges={{this.edges}}
  @onNodesChange={{this.onNodesChange}}
  @onEdgesChange={{this.onEdgesChange}}
  @onConnect={{this.onConnect}}
  @options={{this.options}}
/>
```

It is controlled on purpose, so the specs exercise the change pipeline, and it passes the rest of the config through [`@options`](/guide/getting-started#options-as-one-object).

## Running it

```sh
pnpm install
pnpm test:e2e                                      # builds the addon, then runs all three browsers
pnpm --filter playwright test:ember:chromium       # one browser (needs `pnpm build` first)
pnpm --filter playwright test:ember:ui             # Playwright UI mode
```

Playwright starts `examples/ember` on port 4200 (React uses 3000, Vue 3001, Svelte 5173 upstream). `PLAYWRIGHT_CHROMIUM_PATH` points the Chromium project at a preinstalled browser instead of `playwright install`.

In CI the e2e job runs Chromium, Firefox and WebKit on every push and blocks on failures: every vendored spec that upstream runs for all frameworks passes on all three. The [README](https://github.com/betocantu93/ember-flow#the-11-test-suite) has the counts.

## Unit and rendering tests

Ember-specific behaviour that pointer-driven specs do not reach (args syncing, controlled vs managed, context, teardown) is covered by QUnit rendering tests in `packages/ember-flow/tests`:

```sh
pnpm build   # the tests import ember-xyflow/style.css from the build
pnpm test
```

Three vendored specs run only against React upstream (`connection-hooks`, `nodes-data-hooks`, `measurement-race`). Their scenarios are ported to QUnit in `tests/integration/react-only-specs-test.gts`, with the Ember equivalent of each assertion (for example, React counts renders; the port checks the value keeps its identity so the DOM is untouched). CI also runs QUnit on Ember 6.8 LTS, 6.12 LTS, latest, beta and alpha (`.try.mjs`).

## Performance

`examples/ember` serves xyflow's Stress example at `/examples/stress` (`?n=32` for a 32 x 32 grid, `?visible` for `onlyRenderVisibleElements`, `?minimap`, `?bare`, `?noedges`, `?plain` for a node type that renders only its label). `tests/playwright/perf-stress.mjs` dispatches one pointer event per frame and records the gap between frames, as upstream's FrameRecorder does; `--react` points it at xyflow's own React example for a baseline:

```sh
pnpm --filter ember-examples build && pnpm --filter ember-examples exec vite preview --port 4300
node tests/playwright/perf-stress.mjs http://localhost:4300 n=25
```

Headless Chromium in a CI-class container, frames per second:

| | drag | pan | zoom |
| --- | --- | --- | --- |
| Ember Flow, 625 nodes + 624 edges | 60 | 60 | 60 |
| React Flow, 625 nodes | 60 | 60 | 60 |
| Ember Flow, 1024 nodes + 1023 edges | 56–60 | 57–60 | 56–60 |
| React Flow, 1024 nodes | 60 | 60 | 59 |

Glimmer revalidates every rendered binding after any tracked change, while React re-renders only the components whose selectors changed. So the cost of a frame grows with the number of bindings on screen, not with what changed. Ember Flow keeps that number small: each node, handle and edge sets its attributes (position, class, style, a11y) from one modifier, so it is one tag over the values it reads, not one per attribute. Built-in edge types draw their path directly in the edge wrapper; custom edge types still get the full component API. That took a drag frame at 1k nodes from about 320k tag checks to about 137k.

**Pan and zoom avoid that write.** During a user's pan or zoom gesture the new transform goes straight to the elements that draw it: the viewport, Background, MiniMap, NodeToolbar, EdgeToolbar, NodeResizer and the selection box. The tracked `transform` (and so `flow.viewport` in templates) is written once, at the end of the gesture. Everything you call from JavaScript (`getViewport`, `screenToFlowPosition`, `getZoom`, ...) sees the live value, and `onMove` / `onViewportChange` still fire every frame. The fast path turns itself off, and every frame renders as before, when:

- a component holds `useViewport(this)`, so it renders the live viewport;
- `@onlyRenderVisibleElements` is set, because what is visible changes with the viewport;
- the change is programmatic (`setViewport`, `fitView`, a controlled `@viewport`, ...).

**Custom nodes count too.** Every dynamic value in a node template is a binding checked every frame. Past a few thousand elements, use `@onlyRenderVisibleElements` when the graph is larger than the screen, and keep custom nodes lean.

## Testing your own flows

Render the flow in a container with a size, then wait for nodes to be measured: nodes are `visibility: hidden` until Ember Flow knows their size.

```ts
await render(<template>
  <div style="width: 800px; height: 600px">
    <EmberFlow @nodes={{nodes}} @edges={{edges}} />
  </div>
</template>);

await waitUntil(() =>
  [...document.querySelectorAll<HTMLElement>('.ember-flow__node')].every((node) => node.style.visibility === 'visible'),
);
```
