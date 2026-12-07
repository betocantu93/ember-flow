# `<EmberFlow>`

```gts
import { EmberFlow } from 'ember-xyflow';

<template>
  <EmberFlow @nodes={{this.nodes}} @edges={{this.edges}} @onNodesChange={{this.onNodesChange}} as |flow|>
    {{! rendered on top of the canvas; flow is the FlowStore }}
  </EmberFlow>
</template>
```

Args are React Flow's prop names, camelCased as in React. Every arg below is also accepted inside `@options` (type `EmberFlowOptions`); an explicit arg wins over the same key in `@options`. Defaults are React Flow's.

- **Element:** `...attributes` go on the root `div.ember-flow`.
- **Block:** renders inside the root element, outside the viewport (it does not pan or zoom). Yields the [`FlowStore`](/api/store).
- **Signature:** `EmberFlowSignature<NodeType, EdgeType>`.

The **Status** column says what the current build does with each arg. Almost everything works; the few args that are only stored (accepted and kept in the store, but not read by any feature yet) say so.

## Elements

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@nodes` | `Node[]` | `[]` | works |
| `@edges` | `Edge[]` | `[]` | works |
| `@nodeTypes` | `Record<string, NodeComponent>` | built-ins: `input`, `default`, `output`, `group` | works |
| `@edgeTypes` | `Record<string, EdgeComponent>` | built-ins: `default`, `straight`, `step`, `smoothstep`, `simplebezier` | works |
| `@defaultEdgeOptions` | `DefaultEdgeOptions` | | works (merged under every edge) |
| `@nodeOrigin` | `[number, number]` | `[0, 0]` | works |
| `@nodeExtent` | `CoordinateExtent` | infinite | works |
| `@elevateNodesOnSelect` | `boolean` | `true` | works |
| `@elevateEdgesOnSelect` | `boolean` | `true` | works |
| `@zIndexMode` | `ZIndexMode` | `"basic"` | works |
| `@onlyRenderVisibleElements` | `boolean` | `false` | mount only nodes and edges that meet the pane (unmeasured and dragged nodes always render) |
| `@id` | `string` | `"1"`, `"2"`, ... per flow | works (used in DOM, marker and pattern ids) |

## Viewport

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@defaultViewport` | `Partial<Viewport>` | `{ x: 0, y: 0, zoom: 1 }` | works |
| `@viewport` | `Viewport` | | controlled viewport: later changes move the pane (pair with `@onViewportChange` to follow user pans) |
| `@fitView` | `boolean` | `false` | works |
| `@fitViewOptions` | `FitViewOptions` | | works |
| `@minZoom` | `number` | `0.5` | works |
| `@maxZoom` | `number` | `2` | works |
| `@translateExtent` | `CoordinateExtent` | infinite | works |
| `@preventScrolling` | `boolean` | `true` | works |
| `@zoomOnScroll` | `boolean` | `true` | works |
| `@zoomOnPinch` | `boolean` | `true` | works |
| `@zoomOnDoubleClick` | `boolean` | `true` | works |
| `@panOnScroll` | `boolean` | `false` | works |
| `@panOnScrollSpeed` | `number` | `0.5` | works |
| `@panOnScrollMode` | `PanOnScrollMode` | `"free"` | works |
| `@panOnDrag` | `boolean \| number[]` | `true` | works (`number[]`: mouse buttons that pan) |
| `@paneDragThreshold` | `number` | `1` | works |
| `@panActivationKeyCode` | `KeyCode` | `"Space"` | works |
| `@zoomActivationKeyCode` | `KeyCode` | `"Meta"` on macOS, else `"Control"` | works |
| `@noWheelClassName` | `string` | `"nowheel"` | works |
| `@noPanClassName` | `string` | `"nopan"` | works |

## Interaction

See [Interaction](/guide/interaction) and [Connections](/guide/connections).

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@nodesDraggable` | `boolean` | `true` | works |
| `@nodesConnectable` | `boolean` | `true` | works |
| `@nodesFocusable` | `boolean` | `true` | works |
| `@edgesFocusable` | `boolean` | `true` | works |
| `@elementsSelectable` | `boolean` | `true` | works |
| `@edgesReconnectable` | `boolean` | `true` | works (needs a reconnect callback) |
| `@selectNodesOnDrag` | `boolean` | `true` | works |
| `@nodeDragThreshold` | `number` | `1` | works |
| `@snapToGrid` | `boolean` | `false` | works |
| `@snapGrid` | `[number, number]` | `[15, 15]` | works |
| `@selectionOnDrag` | `boolean` | `false` | works |
| `@selectionMode` | `SelectionMode` | `"full"` | works |
| `@selectionKeyCode` | `KeyCode` | `"Shift"` | works |
| `@multiSelectionKeyCode` | `KeyCode` | `"Meta"` on macOS, else `"Control"` | works |
| `@deleteKeyCode` | `KeyCode` | `"Backspace"` | works (`null` turns it off) |
| `@noDragClassName` | `string` | `"nodrag"` | works |
| `@connectionMode` | `ConnectionMode` | `"strict"` | works |
| `@connectionLineType` | `ConnectionLineType` | `"default"` (bezier) | works |
| `@connectionLineStyle` | `Styles` | | works |
| `@connectionLineOptions` | `{ type?, style?, class?, markerStart?, markerEnd? }` | | works (Vue Flow's form) |
| `@connectionLineComponent` | `ComponentLike<{ Args: ConnectionLineComponentProps }>` | | works |
| `@connectionRadius` | `number` | `20` | works |
| `@connectionDragThreshold` | `number` | `1` | works |
| `@connectOnClick` | `boolean` | `true` | works |
| `@isValidConnection` | `IsValidConnection` | | works |
| `@reconnectRadius` | `number` | `10` | works |
| `@defaultMarkerColor` | `string` | `"#b1b1b7"` | works |
| `@autoPanOnConnect`, `@autoPanOnNodeDrag`, `@autoPanOnNodeFocus`, `@autoPanOnSelection` | `boolean` | `true` | works |
| `@autoPanSpeed` | `number` | `15` | works |
| `@onBeforeDelete` | `OnBeforeDelete` | | works |

## Appearance and accessibility

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@forceColorMode` | `"light" \| "dark"` | | works (adds the class to the root) |
| `@disableKeyboardA11y` | `boolean` | `false` | works |
| `@ariaLabelConfig` | `Partial<AriaLabelConfig>` | xyflow's English labels | works |

## Events

Callbacks are args, not DOM events. Names follow React Flow. Payloads are one object, as in Vue Flow, where React Flow passes several arguments.

| Arg | Payload | Status |
| --- | --- | --- |
| `@onNodesChange` | `NodeChangeset` | works; makes nodes [controlled](/guide/concepts#controlled-vs-managed) |
| `@onEdgesChange` | `EdgeChangeset` | works; makes edges controlled |
| `@onNodesUpdate` | `Node[]` | works (managed mode: the nodes after the store applied a change) |
| `@onEdgesUpdate` | `Edge[]` | works (managed mode) |
| `@onMoveStart`, `@onMove`, `@onMoveEnd` | `{ event, viewport }` | works |
| `@onViewportChangeStart`, `@onViewportChange`, `@onViewportChangeEnd` | `Viewport` | works |
| `@onPaneClick`, `@onPaneContextMenu` | `MouseEvent` | works |
| `@onPaneScroll` | `WheelEvent` | works |
| `@onPaneMouseEnter`, `@onPaneMouseMove`, `@onPaneMouseLeave` | `PointerEvent` | works |
| `@onNodeClick`, `@onNodeDoubleClick`, `@onNodeContextMenu` | `{ event, node }` | works |
| `@onNodeMouseEnter`, `@onNodeMouseMove`, `@onNodeMouseLeave` | `{ event, node }` | works |
| `@onNodeDragStart`, `@onNodeDrag`, `@onNodeDragStop` | `{ event, node, nodes }` | works |
| `@onEdgeClick`, `@onEdgeDoubleClick`, `@onEdgeContextMenu` | `{ event, edge }` | works |
| `@onEdgeMouseEnter`, `@onEdgeMouseMove`, `@onEdgeMouseLeave` | `{ event, edge }` | works |
| `@onSelectionChange` | `{ nodes, edges }` | works |
| `@onSelectionStart`, `@onSelectionEnd` | `PointerEvent` | works (selection box) |
| `@onSelectionDragStart`, `@onSelectionDrag`, `@onSelectionDragStop` | `{ event, node, nodes }` | works (dragging the selection box) |
| `@onSelectionContextMenu` | `{ event, nodes }` | works |
| `@onNodesDelete` | `Node[]` | works |
| `@onEdgesDelete` | `Edge[]` | works |
| `@onDelete` | `{ nodes, edges }` | works |
| `@onConnect` | `Connection` | works |
| `@onConnectStart`, `@onClickConnectStart` | `{ event, nodeId, handleId, handleType }` | works |
| `@onConnectEnd`, `@onClickConnectEnd` | `{ event, connectionState }` | works |
| `@onReconnectStart` | `{ event, edge, handleType }` | works |
| `@onReconnect` | `{ event, edge, connection }` | works |
| `@onReconnectEnd` | `{ event, edge, handleType, connectionState }` | works |
| `@onError` | `(code, message)` | React Flow's codes ([reactflow.dev/error](https://reactflow.dev/error)): `003` / `011` unknown node / edge type, `004` pane without size, `005` parent extent without a parent, `008` edge handle not found, `009` unknown marker type, `010` Handle outside a node, `015` duplicate id, `016` invalid node or edge. Errors found while rendering are reported once each. Without `@onError`, a warning in development |
| `@onInit` | `(flow) => void` | once, when the viewport is ready; receives the flow instance (`getNodes`, `fitView`, `setViewport`, ...) |
| `@onNodesInitialized` | `(nodes) => void` | each time all nodes go from unmeasured to measured |

## Other exports

From `ember-xyflow`:

- Components: `EmberFlow`, `Handle` ([custom nodes](/guide/custom-nodes#handles)).
- Edges: `BaseEdge`, `EdgeText`, `EdgeLabelRenderer`, and the built-in edge components `BezierEdge`, `StraightEdge`, `StepEdge`, `SmoothStepEdge`, `SimpleBezierEdge` ([custom edges](/guide/edges#custom-edges)).
- Plugins: `Background` (and `BackgroundVariant`), `Controls`, `ControlButton`, `MiniMap`, `Panel`, `NodeToolbar`, `EdgeToolbar`, `NodeResizer`, `NodeResizeControl` (and `ResizeControlVariant`), `ViewportPortal` ([plugins](/guide/plugins)).
- Hooks: `useEmberFlow`, `useStore`, `useNodeId`, `useEdgeId`, `useNodes`, `useEdges`, `useViewport`, `useNode`, `useInternalNode`, `useEdge`, `useNodesData`, `useConnection`, `useNodesInitialized`, `useUpdateNodeInternals`, `useKeyPress`, `useNodeConnections`, `useHandleConnections` (deprecated), `useOnViewportChange`, `useOnSelectionChange` ([hooks](/guide/hooks)).
- `FlowStore` (the class, mostly for types), `setupEmberFlow()`, `getSimpleBezierPath`.
- Re-exported from `@xyflow/system`, as React Flow does: `addEdge`, `applyNodeChanges`, `applyEdgeChanges`, `NodeChangeset`, `EdgeChangeset`, `reconnectEdge`, `getBezierPath`, `getSmoothStepPath`, `getStraightPath`, `getIncomers`, `getOutgoers`, `getConnectedEdges`, `getNodesBounds`, `getViewportForBounds`, and the enums `Position`, `MarkerType`, `ConnectionLineType`, `ConnectionMode`, `PanOnScrollMode`, `SelectionMode`.

## `<EmberFlowProvider>`

React Flow's `ReactFlowProvider`. It owns the flow's state so components outside `<EmberFlow>` (a sidebar, a toolbar) can use the hooks; the `<EmberFlow>` inside adopts it, and the state outlives that `<EmberFlow>` being unmounted.

```gts
<EmberFlowProvider @initialNodes={{this.nodes}} @initialEdges={{this.edges}} as |flow|>
  <Sidebar />   {{! useNodes(this), useEmberFlow(this), ... work here }}
  <EmberFlow @onConnect={{this.onConnect}} />
</EmberFlowProvider>
```

| Arg | Type | Notes |
| --- | --- | --- |
| `@initialNodes`, `@initialEdges` | `Node[]`, `Edge[]` | managed mode; `@nodes` / `@onNodesChange` on the `<EmberFlow>` inside take over |
| `@fitView`, `@initialFitViewOptions` | | as on `<EmberFlow>` |
| `@initialMinZoom`, `@initialMaxZoom` | `number` | |
| `@nodeOrigin`, `@nodeExtent`, `@zIndexMode` | | |

The args are read once. One `<EmberFlow>` per provider.

## `<FlowContext>`

The hooks for template-only components: yields `{ flow, nodeId, edgeId }`, where `flow` is what `useEmberFlow` returns.

```gts
const CountNode: TOC<{ Args: NodeProps }> = <template>
  <FlowContext as |ctx|>{{ctx.nodeId}} of {{ctx.flow.nodes.length}}</FlowContext>
</template>;
```

Not built: React Flow's `Attribution` (Ember Flow renders none).
