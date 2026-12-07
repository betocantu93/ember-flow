# `<EmberFlow>`

```gts
import { EmberFlow } from 'ember-flow';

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

The **Status** column says what the current build does with each arg. "Stored" means the value is accepted and kept in the store, but the feature that reads it is not built yet. Those features (dragging, selection, connections, deletion, keyboard a11y) are coming soon.

## Elements

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@nodes` | `Node[]` | `[]` | works |
| `@edges` | `Edge[]` | `[]` | works |
| `@nodeTypes` | `Record<string, NodeComponent>` | built-ins: `input`, `default`, `output`, `group` | works |
| `@edgeTypes` | `Record<string, EdgeComponent>` | built-ins: `default`, `straight`, `step`, `smoothstep`, `simplebezier` | works (`simplebezier` draws a bezier for now) |
| `@defaultEdgeOptions` | `DefaultEdgeOptions` | | works (merged under every edge) |
| `@nodeOrigin` | `[number, number]` | `[0, 0]` | works |
| `@nodeExtent` | `CoordinateExtent` | infinite | works (clamps positions on commit) |
| `@elevateNodesOnSelect` | `boolean` | `true` | works |
| `@elevateEdgesOnSelect` | `boolean` | `true` | works |
| `@zIndexMode` | `ZIndexMode` | `"basic"` | works |
| `@onlyRenderVisibleElements` | `boolean` | `false` | stored |
| `@id` | `string` | `"1"`, `"2"`, ... per flow | works (used in DOM ids) |

## Viewport

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@defaultViewport` | `Partial<Viewport>` | `{ x: 0, y: 0, zoom: 1 }` | works |
| `@viewport` | `Viewport` | | initial value only; controlled viewport coming soon |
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

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@nodesDraggable` | `boolean` | `true` | stored (sets the `draggable` class) |
| `@nodesConnectable` | `boolean` | `true` | stored (sets handle classes) |
| `@nodesFocusable` | `boolean` | `true` | works (`tabindex`, `role`) |
| `@edgesFocusable` | `boolean` | `true` | works |
| `@elementsSelectable` | `boolean` | `true` | stored (sets the `selectable` class) |
| `@edgesReconnectable` | `boolean` | `true` | stored |
| `@selectNodesOnDrag` | `boolean` | `true` | stored |
| `@nodeDragThreshold` | `number` | `1` | stored |
| `@snapToGrid` | `boolean` | `false` | used by `screenToFlowPosition` |
| `@snapGrid` | `[number, number]` | `[15, 15]` | used by `screenToFlowPosition` |
| `@selectionOnDrag` | `boolean` | `false` | stored |
| `@selectionMode` | `SelectionMode` | `"full"` | stored |
| `@selectionKeyCode` | `KeyCode` | `"Shift"` | tracked (disables pan while held) |
| `@multiSelectionKeyCode` | `KeyCode` | `"Meta"` on macOS, else `"Control"` | stored |
| `@deleteKeyCode` | `KeyCode` | `"Backspace"` | stored |
| `@noDragClassName` | `string` | `"nodrag"` | stored (put on handles) |
| `@connectionMode` | `ConnectionMode` | `"strict"` | works for edge handle lookup |
| `@connectionLineType` | `ConnectionLineType` | `"default"` (bezier) | stored |
| `@connectionRadius` | `number` | `20` | stored |
| `@connectOnClick` | `boolean` | `true` | stored |
| `@isValidConnection` | `IsValidConnection` | | stored |
| `@reconnectRadius` | `number` | `10` | stored |
| `@autoPanOnConnect`, `@autoPanOnNodeDrag`, `@autoPanOnNodeFocus`, `@autoPanOnSelection` | `boolean` | `true` | stored |
| `@autoPanSpeed` | `number` | `15` | stored |
| `@onBeforeDelete` | `OnBeforeDelete` | | stored |

## Appearance and accessibility

| Arg | Type | Default | Status |
| --- | --- | --- | --- |
| `@forceColorMode` | `"light" \| "dark"` | | works (adds the class to the root) |
| `@colorMode` | `"light" \| "dark" \| "system"` | | stored; the theme follows a `.dark` ancestor today |
| `@disableKeyboardA11y` | `boolean` | `false` | works (drops `aria-describedby`) |
| `@ariaLabelConfig` | `Partial<AriaLabelConfig>` | xyflow's English labels | works (handle labels) |

## Events

Callbacks are args, not DOM events. Names and payloads follow React Flow.

| Arg | Payload | Status |
| --- | --- | --- |
| `@onNodesChange` | `NodeChangeset` | works (dimension changes today); makes nodes [controlled](/guide/concepts#controlled-vs-managed) |
| `@onEdgesChange` | `EdgeChangeset` | makes edges controlled; no edge changes are emitted yet |
| `@onNodesUpdate` | `Node[]` | works (managed mode: the nodes after the store applied a change) |
| `@onEdgesUpdate` | `Edge[]` | managed mode; no edge changes are emitted yet |
| `@onMoveStart`, `@onMove`, `@onMoveEnd` | `{ event, viewport }` | works |
| `@onViewportChangeStart`, `@onViewportChangeEnd` | `Viewport` | works |
| `@onViewportChange` | `Viewport` | works |
| `@onPaneClick` | `MouseEvent` | works |
| `@onPaneContextMenu` | `MouseEvent` | works |
| `@onError` | `(code, message)` | works (invalid and duplicate ids); without it, a warning is logged in development |
| `@onInit`, `@onNodesInitialized` | | coming soon |
| `@onNodeClick`, `@onEdgeClick` | `{ event, node }` / `{ event, edge }` | coming soon |
| `@onNodeDragStart`, `@onNodeDrag`, `@onNodeDragStop` | | coming soon |
| `@onConnect`, `@onConnectStart`, `@onConnectEnd`, `@onClickConnectStart`, `@onClickConnectEnd` | | coming soon |
| `@onReconnect`, `@onReconnectStart`, `@onReconnectEnd` | | coming soon |
| `@onSelectionChange` | | coming soon |

## Other exports

From `ember-flow`:

- Components: `EmberFlow`, `Handle` ([custom nodes](/guide/custom-nodes#handles)), and the edge components `BaseEdge`, `BezierEdge`, `StraightEdge`, `StepEdge`, `SmoothStepEdge` for custom edges.
- `FlowStore` (the class, mostly for types), `setupEmberFlow()`.
- Re-exported from `@xyflow/system`, as React Flow does: `addEdge`, `applyNodeChanges`, `applyEdgeChanges`, `NodeChangeset`, `EdgeChangeset`, `reconnectEdge`, `getBezierPath`, `getSmoothStepPath`, `getStraightPath`, `getIncomers`, `getOutgoers`, `getConnectedEdges`, `getNodesBounds`, `getViewportForBounds`, and the enums `Position`, `MarkerType`, `ConnectionLineType`, `ConnectionMode`, `PanOnScrollMode`, `SelectionMode`.

::: info Coming soon
`Background`, `Controls`, `MiniMap`, `Panel`, `NodeToolbar`, `NodeResizer`, `EdgeLabelRenderer`, `ViewportPortal`, `EmberFlowProvider` and the hooks.
:::
