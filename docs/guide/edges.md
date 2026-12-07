# Edges

Edges connect a source node to a target node. You can pick a built-in path, add a label and arrow markers, and replace the edge with your own component.

<EmberDemo name="edges" height="400px" />

<<< @/demos/edges.gts

## Edge data

Each edge needs an `id`, a `source` and a `target` node id. When a node has more than one handle of a type, `sourceHandle` / `targetHandle` pick the handle by its `@id`. The full field list is in [Types](/api/types#edge).

`@defaultEdgeOptions` is merged under every edge, for example to give all edges the same marker or type:

```ts
const defaultEdgeOptions = { type: 'smoothstep', markerEnd: { type: MarkerType.ArrowClosed } };
```

## Built-in types

`type` picks the path:

| `type` | Path | Path function |
| --- | --- | --- |
| `default` (or none) | bezier curve | `getBezierPath` |
| `straight` | straight line | `getStraightPath` |
| `step` | right angles | `getSmoothStepPath` with `borderRadius: 0` |
| `smoothstep` | right angles with rounded corners | `getSmoothStepPath` |
| `simplebezier` | bezier with fixed control points | `getSimpleBezierPath` |

`pathOptions` tunes the path: `curvature` for `default`, `borderRadius` and `offset` for `step` and `smoothstep`. An unknown `type` falls back to `default`.

`animated: true` draws a moving dashed line. `style` is an object of CSS properties for the path (`{ stroke: 'red', strokeWidth: 2 }`); `class` adds classes to the edge's `<g>`.

## Labels

| Field | |
| --- | --- |
| `label` | the text, drawn in the middle of the path |
| `labelStyle` | style of the `<text>` |
| `labelShowBg` | draw a background rectangle (default `true`) |
| `labelBgStyle` | style of the background `<rect>` (`{ fill: '#fff' }`) |
| `labelBgPadding` | `[x, y]` padding in pixels |
| `labelBgBorderRadius` | corner radius of the background |

Labels are SVG. For HTML labels (buttons, inputs) write a custom edge with `EdgeLabelRenderer`.

## Markers

`markerStart` and `markerEnd` take a marker type or an object:

```ts
{ id: 'e1', source: '1', target: '2', markerEnd: MarkerType.ArrowClosed }
{ id: 'e2', source: '1', target: '3', markerEnd: { type: MarkerType.Arrow, color: '#f5a524', width: 20, height: 20 } }
```

Types are `MarkerType.Arrow` and `MarkerType.ArrowClosed` (`"arrow"`, `"arrowclosed"`). Object fields: `type`, `color`, `width`, `height`, `markerUnits`, `orient`, `strokeWidth`. Markers without a `color` use `@defaultMarkerColor` (`#b1b1b7`).

## Selecting and deleting

Edges are selectable and focusable like nodes; see [Interaction](/guide/interaction). Per edge: `selectable`, `deletable`, `focusable`, `hidden`, `zIndex` and `ariaLabel`. `interactionWidth` (default 20) is the width of the invisible path that catches clicks. Selected edges render above the others while `@elevateEdgesOnSelect` is on.

## Custom edges

A custom edge is a component that receives [`EdgeProps`](/api/types#components): the edge's fields plus `@sourceX`, `@sourceY`, `@targetX`, `@targetY`, `@sourcePosition` and `@targetPosition`. Register it in `@edgeTypes` and give edges that `type`.

1. Compute a path with a path function. They return `[path, labelX, labelY, ...]`.
2. Draw it with `<BaseEdge @path=...>`. `BaseEdge` adds the interaction path, and draws a label when you pass `@label`, `@labelX` and `@labelY`.
3. Put HTML on the edge with `<EdgeLabelRenderer>`. Its block renders in a layer above the edges that pans and zooms with the flow. Position the content with `transform: translate(-50%, -50%) translate(${labelX}px, ${labelY}px)`, and set `pointer-events: all` on anything clickable (the layer itself ignores the pointer). Add the `nodrag nopan` classes so clicks don't drag or pan.

The `ButtonEdge` in the demo above does all three. Pass `@markerEnd` / `@markerStart` through to `BaseEdge`: they arrive as ready-to-use `url(#...)` values.

Inside a custom edge, `useEmberFlow(this)` returns the flow instance and `useEdgeId(this)` the edge id. See [Hooks](/guide/hooks).

Other exports for custom edges: `EdgeText` (the SVG label on its own), the built-in edge components `BezierEdge`, `StraightEdge`, `StepEdge`, `SmoothStepEdge` and `SimpleBezierEdge`, and [`EdgeToolbar`](/guide/plugins#edgetoolbar).
