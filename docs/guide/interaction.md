# Interaction

Users can drag nodes, select nodes and edges, delete the selection and move nodes with the keyboard. All of it is on by default. This page shows how to turn each part off, change its keys and listen to it.

<EmberDemo name="interaction" height="360px" />

<<< @/demos/interaction.gts

In a [controlled flow](/guide/concepts#controlled-vs-managed) every interaction arrives as a change in `@onNodesChange` / `@onEdgesChange`: `position` while dragging, `select` on selection, `remove` on delete. Apply them (`changes.applyTo(this.nodes)`) or nothing moves. In a managed flow the store applies them itself.

## Dragging

Drag a node to move it. Dragging a selected node moves every selected node.

| Arg | Default | |
| --- | --- | --- |
| `@nodesDraggable` | `true` | flow-wide; a node's `draggable` field overrides it |
| `@nodeDragThreshold` | `1` | pixels the pointer moves before a drag starts |
| `@selectNodesOnDrag` | `true` | dragging a node selects it |
| `@snapToGrid`, `@snapGrid` | `false`, `[15, 15]` | snap positions to a grid |
| `@nodeExtent` | infinite | keep nodes inside a rectangle |
| `@autoPanOnNodeDrag`, `@autoPanSpeed` | `true`, `15` | pan when dragging near the edge of the pane |
| `@noDragClassName` | `"nodrag"` | elements with this class never start a drag |

Per node:

- `draggable: false` locks one node.
- `dragHandle: '.my-handle'` drags the node only from elements matching the selector.
- `parentId: 'group'` makes a child node. Its `position` is relative to the parent. Add `extent: 'parent'` to keep it inside the parent, or `expandParent: true` to grow the parent instead.

Events: `@onNodeDragStart`, `@onNodeDrag`, `@onNodeDragStop`, all with `{ event, node, nodes }`. Dragging a multi-selection box also fires `@onSelectionDragStart`, `@onSelectionDrag`, `@onSelectionDragStop`.

## Selection

- **Click** a node or edge to select it. Click the pane to clear the selection.
- **Multi-select:** hold `@multiSelectionKeyCode` (`Meta` on macOS, `Control` elsewhere) and click.
- **Selection box:** hold `@selectionKeyCode` (`Shift`) and drag on the pane. With <code v-pre>@selectionOnDrag={{true}}</code> a plain drag draws the box (combine with `@panOnDrag` set to other mouse buttons, e.g. `[1, 2]`).
- `@selectionMode`: `"full"` (default) selects nodes fully inside the box, `"partial"` selects nodes it touches. Use `SelectionMode.Full` / `SelectionMode.Partial`.
- After a box selection, the selected nodes get a `NodesSelection` box. Drag it to move them together, or use the arrow keys.

| Arg | Default | |
| --- | --- | --- |
| `@elementsSelectable` | `true` | flow-wide; `selectable` on a node or edge overrides it |
| `@elevateNodesOnSelect` | `true` | selected nodes render above the others |
| `@elevateEdgesOnSelect` | `true` | selected edges render above the others |
| `@autoPanOnSelection` | `true` | pan while the selection box is near the edge of the pane |

Events: `@onSelectionChange` (`{ nodes, edges }`), `@onSelectionStart` and `@onSelectionEnd` (the pointer event), `@onSelectionContextMenu` (`{ event, nodes }`).

From code, the [store](/api/store#selection) has `addSelectedNodes`, `addSelectedEdges`, `removeSelectedNodes`, `removeSelectedEdges` and `resetSelectedElements`. Or set `selected: true` on your own nodes in a controlled flow.

## Deleting

Press `@deleteKeyCode` (`Backspace`) to delete the selected nodes and edges. Deleting a node also deletes its edges. Set <code v-pre>@deleteKeyCode={{null}}</code> to turn the key off, or pass another key (`"Delete"`) or several (`["Backspace", "Delete"]`).

- `deletable: false` on a node or edge protects it.
- `@onBeforeDelete` receives `{ nodes, edges }` and returns a promise of `true` (go on), `false` (cancel) or `{ nodes, edges }` (delete only these).
- `@onNodesDelete`, `@onEdgesDelete` and `@onDelete` (`{ nodes, edges }`) fire after a delete.
- `flow.deleteElements({ nodes, edges })` deletes from code, through the same `@onBeforeDelete` check.

```gts
confirmDelete = async ({ nodes }: { nodes: Node[]; edges: Edge[] }) =>
  nodes.length === 0 || window.confirm(`Delete ${nodes.length} nodes?`);

<template>
  <EmberFlow @nodes={{this.nodes}} @onNodesChange={{this.onNodesChange}} @onBeforeDelete={{this.confirmDelete}} />
</template>
```

## Keyboard and accessibility

Nodes and edges are focusable (`@nodesFocusable`, `@edgesFocusable`, or `focusable` per element).

| Key | On a focused node or edge |
| --- | --- |
| `Tab` | move focus |
| `Enter`, `Space` | select |
| `Escape` | unselect |
| Arrow keys | move the selected nodes by 5px (20px with `Shift`, one grid cell with `@snapToGrid`) |

When a node gets keyboard focus outside the visible area, the viewport pans to it (`@autoPanOnNodeFocus`, default `true`). Screen readers get a description of these keys and an `aria-live` message when a node moves. Change the texts with `@ariaLabelConfig`, or remove the keyboard handling with <code v-pre>@disableKeyboardA11y={{true}}</code>.

## Mouse events

Callbacks get one object, like Vue Flow, under React Flow's names:

| Arg | Payload |
| --- | --- |
| `@onNodeClick`, `@onNodeDoubleClick`, `@onNodeContextMenu`, `@onNodeMouseEnter`, `@onNodeMouseMove`, `@onNodeMouseLeave` | `{ event, node }` |
| `@onEdgeClick`, `@onEdgeDoubleClick`, `@onEdgeContextMenu`, `@onEdgeMouseEnter`, `@onEdgeMouseMove`, `@onEdgeMouseLeave` | `{ event, edge }` |
| `@onPaneClick`, `@onPaneContextMenu` | `MouseEvent` |
| `@onPaneScroll` | `WheelEvent` |
| `@onPaneMouseEnter`, `@onPaneMouseMove`, `@onPaneMouseLeave` | `PointerEvent` |

## Locking the flow

`flow.setInteractive(false)` turns off dragging, connecting and selecting together. The lock button of [`<Controls>`](/guide/plugins#controls) calls it.
