# Types

All types are exported from `ember-xyflow` (`import type { Node } from 'ember-xyflow'`). Most build on `@xyflow/system`'s base types, so they match React Flow's.

## Node

```ts
type Node<NodeData extends Record<string, unknown> = Record<string, unknown>, NodeType extends string | undefined = string | undefined> =
  NodeBase<NodeData, NodeType> & {
    class?: string | null;
    style?: Styles;
    focusable?: boolean;
    ariaRole?: string;
    domAttributes?: Record<string, string | number | boolean | undefined>;
  };
```

From `NodeBase` (React Flow's node fields): `id`, `position`, `data`, `type`, `sourcePosition`, `targetPosition`, `hidden`, `selected`, `dragging`, `draggable`, `selectable`, `connectable`, `deletable`, `dragHandle`, `width`, `height`, `initialWidth`, `initialHeight`, `parentId`, `zIndex`, `extent`, `expandParent`, `ariaLabel`, `origin`, `handles`, `measured`.

Ember Flow differences from React Flow: `class` instead of `className`, and `style` is an object of CSS properties (camelCase or kebab-case; numbers get `px` except for unitless properties).

Typing a node's data and type narrows `@data` in custom nodes:

```ts
type ColorNode = Node<{ color: string }, 'color'>;
```

## Edge

```ts
type Edge<EdgeData extends Record<string, unknown> = Record<string, unknown>, EdgeType extends string | undefined = string | undefined> =
  EdgeBase<EdgeData, EdgeType> & {
    label?: string;
    labelStyle?: Styles;
    labelShowBg?: boolean;
    labelBgStyle?: Styles;
    labelBgPadding?: [number, number];
    labelBgBorderRadius?: number;
    class?: string | null;
    style?: Styles;
    focusable?: boolean;
    reconnectable?: boolean | 'source' | 'target';
    pathOptions?: Record<string, unknown>;
    domAttributes?: Record<string, string | number | boolean | undefined>;
  };
```

From `EdgeBase`: `id`, `source`, `target`, `sourceHandle`, `targetHandle`, `type`, `animated`, `hidden`, `deletable`, `selectable`, `selected`, `data`, `markerStart`, `markerEnd`, `zIndex`, `ariaLabel`, `interactionWidth`.

`markerStart` / `markerEnd` take a `MarkerType` or an `EdgeMarker` object (`{ type, color, width, height, markerUnits, orient, strokeWidth }`). Labels and markers are covered in [Edges](/guide/edges).

## Components

| Type | |
| --- | --- |
| `NodeProps<NodeType>` | args of a custom node component ([table](/guide/custom-nodes#nodeprops)) |
| `EdgeProps<EdgeType>` | args of a custom edge component: `id`, `source`, `target`, `type`, `sourceX`, `sourceY`, `targetX`, `targetY`, `sourcePosition`, `targetPosition`, `sourceHandleId`, `targetHandleId`, `data`, `selected`, `animated`, `selectable`, `deletable`, `reconnectable`, `label` and label styling, `style`, `markerStart`, `markerEnd` (as `url('#...')` strings), `interactionWidth`, `pathOptions` |
| `ConnectionLineComponentProps<NodeType>` | args of a `@connectionLineComponent`: `fromX`, `fromY`, `fromPosition`, `toX`, `toY`, `toPosition`, `fromNode`, `fromHandle`, `toNode`, `toHandle`, `markerStart`, `markerEnd`, `connectionStatus`, `connectionLineType`, `connectionLineStyle`, `pointer` |
| `NodeComponent<NodeType>` | `ComponentLike<{ Args: NodeProps<NodeType> }>` |
| `EdgeComponent<EdgeType>` | `ComponentLike<{ Args: EdgeProps<EdgeType> }>` |
| `NodeTypes` | `Record<string, NodeComponent<any>>`, the `@nodeTypes` value |
| `EdgeTypes` | `Record<string, EdgeComponent<any>>`, the `@edgeTypes` value |
| `EmberFlowSignature<NodeType, EdgeType>` | `<EmberFlow>`'s Glint signature |

## Options and events

| Type | |
| --- | --- |
| `EmberFlowOptions<NodeType, EdgeType>` | every arg of `<EmberFlow>`; the type of `@options` ([list](/api/ember-flow)) |
| `FitViewOptions<NodeType>` | `padding`, `includeHiddenNodes`, `minZoom`, `maxZoom`, `duration`, `ease`, `interpolate`, `nodes` |
| `DefaultEdgeOptions` | edge fields applied to every edge |
| `KeyCode` | `string \| string[] \| null \| boolean`; `null` disables the key |
| `ViewportEvent` | `{ event: MouseEvent \| TouchEvent \| null; viewport: Viewport }`, the payload of `@onMove*` |
| `NodeMouseEvent<NodeType>` | `{ event: MouseEvent; node }`, the payload of `@onNodeClick` and the other node mouse events |
| `NodeDragEvent<NodeType>` | `{ event: MouseEvent \| TouchEvent; node; nodes }`, the payload of `@onNodeDrag*` and `@onSelectionDrag*` |
| `EdgeMouseEvent<EdgeType>` | `{ event: MouseEvent; edge }`, the payload of `@onEdgeClick` and the other edge mouse events |
| `Box<T>` | `{ readonly current: T }`, what most [hooks](/guide/hooks) return |
| `InternalNode<NodeType>` | system's node with `measured` and `internals` (`positionAbsolute`, `z`, `handleBounds`, `userNode`) |
| `Styles` | `Record<string, string \| number \| undefined \| null>` |
| `ClassValue` | `string \| undefined \| null` |
| `PanZoomInstance` | `@xyflow/system`'s pan/zoom instance (`store.panZoom`) |

## Plugins

| Type | |
| --- | --- |
| `BackgroundSignature`, `ControlsSignature`, `MiniMapSignature`, `NodeToolbarSignature` | Glint signatures of the plugins |
| `MiniMapNodeProps` | args of a MiniMap `@nodeComponent` |
| `MiniMapNodeFunc` | `(node: InternalNode) => string \| undefined`, for `@nodeColor`, `@nodeStrokeColor`, `@nodeClassName` |
| `MiniMapNodeEvent` | `{ event, node, connectedEdges }`, the payload of the MiniMap node events |
| `NodeResizeControlArgs` | args of `NodeResizeControl` |
| `ResizeEvent<P>` | `{ event, params }`, the payload of the resize events |
| `ResizeParams`, `ShouldResize`, `ControlPosition` | re-exported from `@xyflow/system` |

## From @xyflow/system

Re-exported types: `ColorMode`, `Connection`, `Viewport`, `XYPosition`, `Rect`, `NodeChange`, `EdgeChange`, `ResizeParams`, `ShouldResize`, `ControlPosition`. The classes `NodeChangeset` and `EdgeChangeset` are exported as values (`changes.toArray()`, `changes.applyTo(nodes)`, `changes.getForNode(id)`, `changes.isEmpty()`, ...).
