# ember-flow

Node-based UIs for Ember: a port of [xyflow](https://github.com/xyflow/xyflow) (React Flow / Svelte Flow / Vue Flow) built on the framework-agnostic `@xyflow/system` core. Pan and zoom, dragging, selection, connections, reconnecting, edge labels and markers, sub flows, hooks, and the plugins (Background, Controls, MiniMap, Panel, NodeToolbar, EdgeToolbar, NodeResizer, ViewportPortal).

**[Docs and live examples](https://betocantu93.github.io/ember-flow/)**

## Install

```sh
pnpm add ember-xyflow
```

A v2 addon: works in Vite/Embroider apps and in classic apps with ember-auto-import v2. Ember 6.8+.

## Usage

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

Args use React Flow's prop and callback names; callbacks get one object (`@onNodeClick` receives `{ event, node }`).

## Tested against xyflow's own suite

xyflow's framework-agnostic Playwright specs run unmodified against Ember Flow on Chromium, Firefox and WebKit in CI. At 1,000 nodes, drag, pan and zoom run at 56–60fps, like React Flow. Details in the [repository](https://github.com/betocantu93/ember-flow).

## License

MIT. Ember Flow builds on xyflow (MIT, © webkid GmbH).
