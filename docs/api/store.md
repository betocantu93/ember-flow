# FlowStore

Each `<EmberFlow>` owns one `FlowStore` (`store/flow-store.ts`). It is the flow's state and its instance API, the equivalent of React Flow's `ReactFlowInstance` plus its internal store. Get it from the block:

```gts
<EmberFlow @nodes={{this.nodes}} as |flow|>
  <button type="button" {{on "click" (fn flow.zoomIn (hash duration=200))}}>+</button>
</EmberFlow>
```

To call it from a component class, hand it out from the block (for example with a modifier or a component that receives <code v-pre>@flow={{flow}}</code>). Hooks such as `useEmberFlow(this)` are coming soon.

The methods are arrow functions bound to the store, so they can be passed around directly (<code v-pre>{{on "click" flow.fitView}}</code> works; note that the click event then becomes the first argument).

## Viewport

All viewport helpers that animate return `Promise<boolean>`: `true` when the transition finished, `false` when it was interrupted (by a user gesture or a later call) or the flow is not ready yet. Pass `{ duration }` in milliseconds to animate; without it the change is immediate.

| Method | Returns | |
| --- | --- | --- |
| `fitView(options?: FitViewOptions)` | `Promise<boolean>` | Fit the nodes into view. Options: `padding`, `duration`, `ease`, `interpolate`, `minZoom`, `maxZoom`, `includeHiddenNodes`, `nodes` (fit only these). Calls made while a fit is queued or running share one promise (React Flow semantics). If nodes are not measured yet, the fit waits for them. |
| `zoomIn(options?)` | `Promise<boolean>` | Zoom in by a factor of 1.2. |
| `zoomOut(options?)` | `Promise<boolean>` | Zoom out by a factor of 1.2. |
| `zoomTo(zoom, options?)` | `Promise<boolean>` | Zoom to an absolute level, clamped to `@minZoom`/`@maxZoom`. |
| `getZoom()` | `number` | Current zoom. |
| `setViewport(viewport: Partial<Viewport>, options?)` | `Promise<boolean>` | Set `x`, `y` and/or `zoom`; missing keys keep their value. |
| `getViewport()` | `Viewport` | `{ x, y, zoom }`. Also the `viewport` getter. |
| `setCenter(x, y, options?: { zoom?, duration?, ... })` | `Promise<boolean>` | Center the view on a flow-space point. Zoom defaults to `@maxZoom`, as in React Flow. |
| `fitBounds(bounds: Rect, options?: { padding?, duration?, ... })` | `Promise<boolean>` | Fit a flow-space rectangle into view. |
| `panBy(delta: XYPosition)` | `Promise<boolean>` | Pan by a screen-space delta, respecting `@translateExtent`. Resolves `true` if the viewport moved. |
| `screenToFlowPosition(point, options?: { snapToGrid? })` | `XYPosition` | Screen (client) coordinates to flow coordinates, e.g. for drop targets. Snaps to `@snapGrid` when `@snapToGrid` is on. |
| `flowToScreenPosition(point)` | `XYPosition` | Flow coordinates to screen (client) coordinates. |

## Nodes and edges

| Method | Returns | |
| --- | --- | --- |
| `getNodes()` | `Node[]` | The current nodes (in managed mode, including the store's own changes). |
| `getNode(id)` | `Node \| undefined` | The user node object. |
| `getInternalNode(id)` | `InternalNode \| undefined` | System's internal node: `measured`, `internals.positionAbsolute`, `internals.handleBounds`, `internals.z`. |
| `setNodes(nodes \| (nodes) => nodes)` | `void` | Replace the store's nodes. In controlled mode the next `@nodes` you pass replaces them again: update your own state instead. |
| `getEdges()` | `Edge[]` | |
| `getEdge(id)` | `Edge \| undefined` | |
| `setEdges(edges \| (edges) => edges)` | `void` | |
| `toObject()` | `{ nodes, edges, viewport }` | A shallow copy, for saving a flow. |

::: info Coming soon
The rest of React Flow's instance: `addNodes`, `addEdges`, `updateNode`, `updateNodeData`, `updateEdge`, `deleteElements`, `getIntersectingNodes`, `isNodeIntersecting`, `getNodesBounds`, `getHandleConnections`.
:::

## State

Tracked fields: reading them in a getter or template re-renders when they change. Treat them as read-only; change a flow through its args or the methods above.

| Field | Type | |
| --- | --- | --- |
| `id` | `string` | flow id (`@id` or a counter) |
| `nodes`, `edges` | `Node[]`, `Edge[]` | current arrays |
| `nodeLookup` | `Map<string, InternalNode>` | tracked per id |
| `edgeLookup` | `Map<string, Edge>` | tracked per id |
| `transform` | `[x, y, zoom]` | the viewport as a tuple |
| `viewport` | `Viewport` | getter over `transform` |
| `width`, `height` | `number` | size of the pane in pixels |
| `nodesInitialized` | `boolean` | every visible node has been measured |
| `viewportInitialized` | `boolean` | pan/zoom is installed and the pane has a size |
| `nodeIds`, `edgeIds` | `string[]` | in render order; the same array while membership is unchanged |
| `paneDragging` | `boolean` | a pan gesture is in progress |
| `panZoom` | `PanZoomInstance \| null` | `@xyflow/system`'s pan/zoom instance |
| `domNode` | `HTMLDivElement \| null` | the root `.ember-flow` element |

Plus one tracked field per [config arg](/api/ember-flow) (`minZoom`, `panOnDrag`, `snapGrid`, ...) holding the resolved value.

## Lower level

These exist for Ember Flow's own components and for advanced integrations:

- `commitNodes(nodes)`, `commitEdges(edges)`: the single write path. Adopts nodes into `@xyflow/system`'s lookups and mirrors the changed ids into the tracked lookups.
- `triggerNodesChange(changeset)`, `triggerEdgesChange(changeset)`: hand a changeset to `@onNodesChange` (controlled) or apply it (managed).
- `updateNodeInternals(updates)`: re-measure nodes (called by the node `ResizeObserver`).
- `systemNodeLookup`, `systemEdgeLookup`, `connectionLookup`: the plain maps `@xyflow/system` mutates. Not tracked.
