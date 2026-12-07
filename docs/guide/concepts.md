# Concepts

Ember Flow follows React Flow's model. If you know React Flow (or Vue Flow / Svelte Flow), most of this page is a translation table.

## Nodes and edges are data

Nodes and edges are plain objects you own. Ember Flow never mutates them: to change a node, create a new node object (and a new array). Unchanged objects keep their identity, and `@xyflow/system` uses that identity to skip work, so only the nodes that changed re-render.

```ts
this.nodes = this.nodes.map((node) => (node.id === id ? { ...node, data: { ...node.data, label } } : node));
```

## The store

Every `<EmberFlow>` creates one [`FlowStore`](/api/store): a plain class with `@tracked` fields, no Ember base class, destroyed with the component.

- **What templates read** (`nodes`, `edges`, `transform`, the config options) is tracked. Reading a field in a getter or template is the "selector": autotracking re-renders only what read it. The node and edge lookups are tracked maps with one tag per id, so a change to one node re-renders one node.
- **What `@xyflow/system` mutates in hot paths** (its node, edge and connection lookups) lives in plain `Map`s. After each system call the store copies only the changed ids into the tracked lookups.
- **Args flow in after render.** A modifier on the root element compares the args with their previous values and writes only what changed into the store (React Flow's `StoreUpdater`, Vue Flow's `useWatchProps`). The constructor applies the first set, so the first paint is already correct.

The store is yielded by `<EmberFlow>`'s block. Its methods are the flow instance API ([`fitView`, `setCenter`, `zoomTo`, ...](/api/store)).

```gts
<EmberFlow @nodes={{this.nodes}} as |flow|>
  <button type="button" {{on "click" (fn flow.fitView (hash duration=300))}}>Fit</button>
</EmberFlow>
```

Components rendered inside the flow (custom nodes and edges, plugins, anything in the block) reach the same store with [hooks](/guide/hooks): `useEmberFlow(this)`, `useNodes(this)`, `useNodesData(this, ids)`, ... Code outside `<EmberFlow>` either uses the yielded store, or wraps both in [`<EmberFlowProvider>`](/api/ember-flow#emberflowprovider) so the hooks work there too.

## Context

Custom nodes need to know which node and which flow they belong to without you passing them down. `<EmberFlow>` provides its store, and each node wrapper provides its node id, through component-tree context (`ember-provide-consume-context`, wrapped by Ember Flow so it can switch to a native Ember API when one ships). This is how `<Handle>`, `NodeToolbar`, `NodeResizer` and the [hooks](/guide/hooks) find their flow and node.

The context runtime patches Glimmer once at startup. Importing `ember-xyflow` does it; [`setupEmberFlow()`](/guide/getting-started#install) does it explicitly.

## Controlled vs managed

Decided separately for nodes and edges when the flow is created:

| You pass | Mode | What happens |
| --- | --- | --- |
| `@nodes` and `@onNodesChange` | controlled | The flow calls `@onNodesChange(changes)` with a `NodeChangeset`. Nothing changes until you pass new `@nodes`, typically `applyNodeChanges(this.nodes, changes)`. |
| `@nodes` only | managed | `@nodes` seeds the store, and seeds it again whenever you pass a different array. The store applies its own changes. Read them back with `flow.getNodes()` or `@onNodesUpdate(nodes)`. |
| neither | managed, empty | Drive it through the store: `flow.setNodes(...)`. |

`@edges` / `@onEdgesChange` / `@onEdgesUpdate` work the same way.

Controlled is React Flow's model and the one to pick when nodes live in your own state (undo, persistence, validation). Managed is React Flow's `defaultNodes` or Vue Flow's `v-model`: less code when the flow owns its state.

## The viewport

The canvas pans and zooms with `XYPanZoom` from `@xyflow/system` (d3-zoom underneath). The viewport is `{ x, y, zoom }`: the flow-space origin sits at `(x, y)` in screen pixels, scaled by `zoom`.

- `@defaultViewport` sets the starting viewport; `@fitView` fits the nodes once they are measured instead.
- `@minZoom` / `@maxZoom` (defaults 0.5 and 2), `@translateExtent`, `@panOnDrag`, `@panOnScroll`, `@zoomOnScroll`, `@zoomOnPinch`, `@zoomOnDoubleClick` and the activation keys shape the interaction.
- `@onMoveStart`, `@onMove`, `@onMoveEnd` and `@onViewportChange` report changes.
- The [store's viewport helpers](/api/store#viewport) move it from code. They return promises that resolve `true` when the transition finishes and `false` when it is interrupted.

## Theming

`ember-xyflow/style.css` is xyflow's default theme with class names renamed to `ember-flow__*`. It is themed through xyflow's `--xy-*` CSS variables, and its rules sit in a `@layer xyflow`, so any unlayered CSS of yours overrides them. Dark mode follows a `.dark` class on an ancestor (this site toggles one on `<html>`), or force it with `@forceColorMode="dark"`.
