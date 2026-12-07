# FlowStore

Each `<EmberFlow>` owns one `FlowStore` (`store/flow-store.ts`). It is the flow's state and its instance API, the equivalent of React Flow's `ReactFlowInstance` plus its internal store. Get it from the block:

```gts
<EmberFlow @nodes={{this.nodes}} as |flow|>
  <button type="button" {{on "click" (fn flow.zoomIn (hash duration=200))}}>+</button>
</EmberFlow>
```

Components rendered inside the flow (custom nodes and edges, plugins, block content) get it with [`useEmberFlow(this)`](/guide/hooks). The component that renders `<EmberFlow>` is outside the flow: it uses the block, or passes <code v-pre>@flow={{flow}}</code> to a child.

The methods are arrow functions bound to the store, so they can be passed around directly (<code v-pre>{{on "click" flow.fitView}}</code> works; note that the click event then becomes the first argument).

## Viewport

All viewport helpers that animate return `Promise<boolean>`: `true` when the transition finished, `false` when it was interrupted (by a user gesture or a later call) or the flow is not ready yet. Pass `{ duration }` in milliseconds to animate; without it the change is immediate.

| Method | Returns | |
| --- | --- | --- |
| `fitView(options?: FitViewOptions)` | `Promise<boolean>` | Fit the nodes into view. Options: `padding` (a number is pixels; or a string such as `'10%'` or `'24px'`; default `'5%'`), `duration`, `ease`, `interpolate`, `minZoom`, `maxZoom`, `includeHiddenNodes`, `nodes` (fit only these). Calls made while a fit is queued or running share one promise (React Flow semantics). If nodes are not measured yet, the fit waits for them. |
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

The update methods follow React Flow: in a managed flow the store applies them; in a controlled flow they become `add`, `replace` and `remove` changes in `@onNodesChange` / `@onEdgesChange`, and nothing changes until you apply them.

| Method | Returns | |
| --- | --- | --- |
| `getNodes()` | `Node[]` | The current nodes (in managed mode, including the store's own changes). |
| `getNode(id)` | `Node \| undefined` | The user node object. |
| `getInternalNode(id)` | `InternalNode \| undefined` | System's internal node: `measured`, `internals.positionAbsolute`, `internals.handleBounds`, `internals.z`. |
| `setNodes(nodes \| (nodes) => nodes)` | `void` | Replace the nodes. |
| `addNodes(node \| nodes)` | `void` | Append nodes. |
| `updateNode(id, update \| (node) => update, { replace? })` | `void` | Merge `update` into the node, or replace it with `{ replace: true }`. |
| `updateNodeData(id, data \| (node) => data, { replace? })` | `void` | Merge into the node's `data`, or replace it. |
| `getEdges()` | `Edge[]` | |
| `getEdge(id)` | `Edge \| undefined` | |
| `setEdges(edges \| (edges) => edges)` | `void` | |
| `addEdges(edge \| edges)` | `void` | |
| `updateEdge(id, update \| (edge) => update, { replace? })` | `void` | |
| `updateEdgeData(id, data \| (edge) => data, { replace? })` | `void` | |
| `deleteElements({ nodes?, edges? })` | `Promise<{ deletedNodes, deletedEdges }>` | Delete by id, with the nodes' edges. Runs `@onBeforeDelete` and fires the delete events. |
| `getNodeConnections({ nodeId, type?, handleId? })` | `NodeConnection[]` | Connections of a node or one of its handles. |
| `getHandleConnections({ nodeId, type, id? })` | `NodeConnection[]` | Deprecated; use `getNodeConnections`. |
| `toObject()` | `{ nodes, edges, viewport }` | A shallow copy, for saving a flow. |

## Geometry

| Method | Returns | |
| --- | --- | --- |
| `getNodesBounds(nodes)` | `Rect` | Bounding box of nodes, internal nodes or ids, in flow coordinates. |
| `getIntersectingNodes(nodeOrRect, partially = true, nodes?)` | `Node[]` | Nodes that overlap a node (by object or `{ id }`) or a `Rect`. With `partially: false`, only nodes fully inside. |
| `isNodeIntersecting(nodeOrRect, area, partially = true)` | `boolean` | Whether a node or rect overlaps `area`. |

## Selection

| Method | |
| --- | --- |
| `getSelectedNodes()`, `getSelectedEdges()` | The selected elements. |
| `addSelectedNodes(nodes)`, `addSelectedEdges(edges)` | Select by `{ id }`. Replaces the selection unless the multi-selection key is held. |
| `removeSelectedNodes(nodes?)`, `removeSelectedEdges(edges?)` | Unselect these, or all. |
| `resetSelectedElements()` | Unselect everything (no-op while `@elementsSelectable` is off). |
| `setInteractive(isInteractive)` | Turn dragging, connecting and selecting on or off together (the `Controls` lock button). |

## Subscriptions

`subscribe('viewport', { onStart?, onChange?, onEnd? })` and `subscribe('selection', { onChange })` return an unsubscribe function. The hooks `useOnViewportChange` and `useOnSelectionChange` call them and unsubscribe for you.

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
| `connection` | `ConnectionState` | the connection being dragged (`inProgress`, `fromNode`, `fromHandle`, `toNode`, `isValid`, ...) |
| `connectionClickStartHandle` | `HandleBounds \| null` | the handle a click connection started from |
| `userSelectionActive`, `userSelectionRect` | `boolean`, `SelectionRect \| null` | the selection box being drawn |
| `nodesSelectionActive` | `boolean` | the `NodesSelection` box around the selected nodes is shown |
| `multiSelectionActive` | `boolean` | the multi-selection key is held (getter) |
| `ariaLiveMessage` | `string` | the last screen-reader announcement |
| `panZoom` | `PanZoomInstance \| null` | `@xyflow/system`'s pan/zoom instance |
| `domNode` | `HTMLDivElement \| null` | the root `.ember-flow` element |

Plus one tracked field per [config arg](/api/ember-flow) (`minZoom`, `panOnDrag`, `snapGrid`, ...) holding the resolved value.

## Lower level

These exist for Ember Flow's own components and for advanced integrations:

- `commitNodes(nodes)`, `commitEdges(edges)`: the single write path. Adopts nodes into `@xyflow/system`'s lookups and mirrors the changed ids into the tracked lookups.
- `triggerNodesChange(changeset)`, `triggerEdgesChange(changeset)`: hand a changeset to `@onNodesChange` (controlled) or apply it (managed).
- `updateNodeInternals(updates)`: re-measure nodes (called by the node `ResizeObserver`).
- `systemNodeLookup`, `systemEdgeLookup`, `connectionLookup`: the plain maps `@xyflow/system` mutates. Not tracked; `connectionRev` (tracked) changes whenever `connectionLookup` does.
- `startConnection`, `clickConnect`, `updateConnection`, `cancelConnection`, `updateNodePositions`, `moveSelectedNodes`, `handleNodeClick`: what `<Handle>`, the node wrapper and the drag modifier call.
- `emit(name, ...args)`: call a callback arg by name.
