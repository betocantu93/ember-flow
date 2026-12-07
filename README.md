# Ember Flow

Node-based UIs for Ember: a port of [xyflow](https://github.com/xyflow/xyflow) (React Flow / Svelte Flow / Vue Flow) built on the framework-agnostic `@xyflow/system` core.

> **Status: 0.x, early.** `pnpm add ember-xyflow`. [Docs and live examples](https://betocantu93.github.io/ember-flow/). Feature-complete against xyflow's shared test suite: pan/zoom, dragging, selection, connections, reconnecting, edge labels and markers, sub flows, hooks, and the plugins (Background, Controls, MiniMap, Panel, NodeToolbar, EdgeToolbar, NodeResizer, ViewportPortal). Releasing: [RELEASE.md](./RELEASE.md).

```gts
import { tracked } from '@glimmer/tracking';
import Component from '@glimmer/component';
import { addEdge, Background, Controls, EmberFlow, MiniMap, type Connection, type Edge, type EdgeChangeset, type Node, type NodeChangeset } from 'ember-xyflow';
import 'ember-xyflow/style.css';

export default class MyFlow extends Component {
  @tracked nodes: Node[] = [
    { id: '1', type: 'input', position: { x: 0, y: 0 }, data: { label: 'Hello' } },
    { id: '2', position: { x: 0, y: 120 }, data: { label: 'World' } },
  ];
  @tracked edges: Edge[] = [{ id: '1-2', source: '1', target: '2' }];

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));
  onConnect = (connection: Connection) => (this.edges = addEdge(connection, this.edges));

  <template>
    <div style="height: 500px">
      <EmberFlow
        @nodes={{this.nodes}}
        @edges={{this.edges}}
        @onNodesChange={{this.onNodesChange}}
        @onEdgesChange={{this.onEdgesChange}}
        @onConnect={{this.onConnect}}
        @fitView={{true}}
      >
        <Background />
        <Controls />
        <MiniMap />
      </EmberFlow>
    </div>
  </template>
}
```

Args use React Flow's prop and callback names; callbacks get one object (`@onNodeClick` receives `{ event, node }`). Ember 6.8+.

## The 1:1 test suite

xyflow's framework-agnostic Playwright specs are vendored byte-for-byte in [`tests/playwright/e2e`](./tests/playwright/e2e) (pinned in `UPSTREAM.json`) and run against Ember with `FRAMEWORK=ember`. CI fails if a vendored file is edited; parity is reached by changing Ember Flow, never the tests.

| Browser | Passed | Skipped upstream | Failed |
| --- | --- | --- | --- |
| Chromium | 85 | 7 | 0 |
| Firefox | 82 | 10 | 0 |
| WebKit | 82 | 10 | 0 |

92 specs per browser. Skips are upstream's own conditions (React-only hook regressions, CDP touch input on Chromium only, Vue-specific `fitView` promise behavior); the three React-only specs are ported to QUnit. CI runs all three browsers on every push and blocks on failures.

Performance: 60fps on xyflow's Stress example (625 nodes), like React Flow. At 1,000 nodes, drag, pan and zoom stay at 56–60fps, also like React Flow. Numbers and the reason in [the testing guide](./docs/guide/testing.md#performance).

## Layout

| Path | What |
| --- | --- |
| `packages/ember-flow` | The v2 addon (`ember-xyflow` on npm) |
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
