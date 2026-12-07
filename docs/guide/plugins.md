# Plugins

Ember Flow ships React Flow's add-on components: a background grid, zoom controls, a minimap, panels, toolbars, a node resizer and a viewport portal. Import them from `ember-xyflow`. Flow-level plugins go in `<EmberFlow>`'s block; `NodeResizer`, `NodeToolbar` and `EdgeToolbar` go inside a custom node or edge.

<EmberDemo name="plugins" height="400px" />

<<< @/demos/plugins.gts

## Background

A dotted, lined or crossed grid that pans and zooms with the flow.

```gts
<EmberFlow @nodes={{this.nodes}}>
  <Background @variant="lines" @gap={{24}} @color="#eee" />
</EmberFlow>
```

| Arg | Default | |
| --- | --- | --- |
| `@variant` | `"dots"` | `"dots"`, `"lines"` or `"cross"` (also `BackgroundVariant.Dots`, ...) |
| `@gap` | `20` | distance between pattern repeats, or `[x, y]` |
| `@size` | `1` (`6` for `cross`) | dot radius or cross size |
| `@lineWidth` | `1` | stroke width of lines and crosses |
| `@offset` | `0` | pattern offset, or `[x, y]` |
| `@color` | theme | pattern color |
| `@bgColor` | theme | background color |
| `@id` | | needed when a flow has more than one `Background` |
| `@patternClassName` | | class for the pattern element |

Stack backgrounds by giving each an `@id`:

```gts
<Background @id="minor" @variant="lines" @gap={{10}} />
<Background @id="major" @variant="lines" @gap={{100}} @color="#ccc" />
```

## Controls

Zoom in, zoom out, fit view and a lock button, in a panel.

| Arg | Default | |
| --- | --- | --- |
| `@showZoom`, `@showFitView`, `@showInteractive` | `true` | show each button |
| `@fitViewOptions` | | options for the fit view button |
| `@position` | `"bottom-left"` | a panel position (below) |
| `@orientation` | `"vertical"` | or `"horizontal"` |
| `@ariaLabel` | from `@ariaLabelConfig` | |
| `@onZoomIn`, `@onZoomOut`, `@onFitView` | | called after the button's action |
| `@onInteractiveChange` | | called with the new interactive state after the lock button |

Add your own buttons with `ControlButton` in the default block (after the built-in buttons) or in `<:top>` (before them). Replace the icons with the named blocks `<:zoomInIcon>`, `<:zoomOutIcon>`, `<:fitViewIcon>`, `<:lockIcon>` and `<:unlockIcon>`.

```gts
<Controls @showInteractive={{false}}>
  <:default>
    <ControlButton @label="Reset" {{on "click" this.reset}}>↺</ControlButton>
  </:default>
</Controls>
```

The lock button calls `flow.setInteractive(isInteractive)`, which turns dragging, connecting and selecting on or off together.

## MiniMap

An overview of every node, with the visible area highlighted.

| Arg | Default | |
| --- | --- | --- |
| `@position` | `"bottom-right"` | a panel position |
| `@width`, `@height` | `200`, `150` | size in pixels |
| `@pannable` | `false` | drag the minimap to pan the flow |
| `@zoomable` | `false` | scroll on the minimap to zoom the flow |
| `@inversePan`, `@zoomStep`, `@offsetScale` | | fine-tune panning and zooming |
| `@nodeColor`, `@nodeStrokeColor`, `@nodeClassName` | | a string, or a function `(node: InternalNode) => string` |
| `@nodeBorderRadius`, `@nodeStrokeWidth` | `5`, theme | node shape |
| `@nodeComponent` | | your own component for each node; receives `MiniMapNodeProps` (`@x`, `@y`, `@width`, `@height`, `@color`, `@selected`, ...) |
| `@bgColor`, `@maskColor`, `@maskStrokeColor`, `@maskStrokeWidth`, `@maskBorderRadius` | theme | colors of the background and the mask outside the visible area |
| `@ariaLabel` | from `@ariaLabelConfig` | |
| `@onClick` | | `{ event, position }`, the clicked point in flow coordinates |
| `@onNodeClick`, `@onNodeDoubleClick`, `@onNodeMouseEnter`, `@onNodeMouseMove`, `@onNodeMouseLeave` | | `{ event, node, connectedEdges }` |

```gts
const nodeColor = (node: InternalNode) => (node.type === 'input' ? '#0041d0' : '#ff0072');

<template>
  <MiniMap @nodeColor={{nodeColor}} @pannable={{true}} @zoomable={{true}} />
</template>
```

## Panel

Positions any content over the flow. It does not pan or zoom.

```gts
<Panel @position="top-right">
  <button type="button" {{on "click" this.save}}>Save</button>
</Panel>
```

`@position`: `"top-left"` (default), `"top-center"`, `"top-right"`, `"bottom-left"`, `"bottom-center"`, `"bottom-right"`, `"center-left"`, `"center-right"`. `@label` sets `aria-label`. `Controls` and `MiniMap` use the same positions.

## NodeToolbar

A toolbar next to a node. It stays the same size at every zoom level. Put it inside a custom node.

```gts
const ToolbarNode: TOC<{ Args: NodeProps<Node<{ label: string }>> }> = <template>
  <NodeToolbar @position={{Position.Top}}>
    <button type="button">Copy</button>
    <button type="button">Delete</button>
  </NodeToolbar>
  {{@data.label}}
</template>;
```

| Arg | Default | |
| --- | --- | --- |
| `@nodeId` | the surrounding node | an id, or several ids for one toolbar over a group of nodes |
| `@isVisible` | while the node is the only selected node | `true` to always show it |
| `@position` | `Position.Top` | side of the node |
| `@offset` | `10` | distance from the node in pixels |
| `@align` | `"center"` | `"start"`, `"center"` or `"end"` |

## EdgeToolbar

The same for edges. Put it inside a [custom edge](/guide/edges#custom-edges) and anchor it at the label position the path function returns.

```gts
<BaseEdge @id={{@id}} @path={{this.path.[0]}} @markerEnd={{@markerEnd}} />
<EdgeToolbar @edgeId={{@id}} @x={{this.path.[1]}} @y={{this.path.[2]}}>
  <button type="button">Edit</button>
</EdgeToolbar>
```

| Arg | Default | |
| --- | --- | --- |
| `@edgeId` | required | |
| `@x`, `@y` | required | anchor in flow coordinates |
| `@isVisible` | while the edge is selected | |
| `@alignX` | `"center"` | `"left"`, `"center"` or `"right"` |
| `@alignY` | `"center"` | `"top"`, `"center"` or `"bottom"` |

## NodeResizer

Resize lines on every side and handles on every corner of a node. Put it inside a custom node.

```gts
const ResizableNode: TOC<{ Args: NodeProps<Node<{ label: string }>> }> = <template>
  <NodeResizer @minWidth={{100}} @minHeight={{50}} @isVisible={{@selected}} />
  {{@data.label}}
</template>;
```

| Arg | Default | |
| --- | --- | --- |
| `@isVisible` | `true` | show the controls |
| `@nodeId` | the surrounding node | |
| `@minWidth`, `@minHeight`, `@maxWidth`, `@maxHeight` | | size limits |
| `@keepAspectRatio` | `false` | |
| `@color` | theme | color of lines and handles |
| `@autoScale` | `true` | keep the handles the same size when zooming out |
| `@handleClassName`, `@handleStyle`, `@lineClassName`, `@lineStyle` | | styling |
| `@shouldResize` | | `(event, params) => boolean`; return `false` to block a resize step |
| `@onResizeStart`, `@onResize`, `@onResizeEnd` | | `{ event, params }`; `params` has `x`, `y`, `width`, `height` (and `direction` in `@onResize`) |

Resizing changes the node's `width` and `height` (and its `position` when resizing from the top or left) through `dimensions` and `position` changes. Size resizable nodes with `width` / `height`, not `style.width`: an explicit `style.width` wins over the resized size, as in Vue Flow.

For one control, use `NodeResizeControl`. It takes the same limit, color and event args (not the visibility and styling ones; use `class` and `@style`), plus `@variant` (`"handle"` or `"line"`, also `ResizeControlVariant`), `@position` (`"bottom-right"` by default for handles, `"right"` for lines) and `@resizeDirection` (`"horizontal"` or `"vertical"`). Its block renders inside the control, for a custom icon.

```gts
<NodeResizeControl @position="bottom-right" @minWidth={{80}}>
  <span class="my-resize-icon">↘</span>
</NodeResizeControl>
```

## ViewportPortal

Renders its block inside the viewport, so it pans and zooms with the nodes. Use flow coordinates.

```gts
<EmberFlow @nodes={{this.nodes}}>
  <ViewportPortal>
    <div style="position: absolute; transform: translate(100px, -50px)">Above the nodes</div>
  </ViewportPortal>
</EmberFlow>
```
