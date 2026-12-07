# Types

All types are exported from `ember-flow` (`import type { Node } from 'ember-flow'`). Most build on `@xyflow/system`'s base types, so they match React Flow's.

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

::: info Coming soon
Edge labels and markers render with the edges milestone; the fields are already part of the type.
:::

## Components

| Type | |
| --- | --- |
| `NodeProps<NodeType>` | args of a custom node component ([table](/guide/custom-nodes#nodeprops)) |
| `EdgeProps<EdgeType>` | args of a custom edge component: `id`, `source`, `target`, `sourceX`, `sourceY`, `targetX`, `targetY`, `sourcePosition`, `targetPosition`, `sourceHandleId`, `targetHandleId`, `data`, `selected`, `animated`, `label` and label styling, `style`, `markerStart`, `markerEnd`, `interactionWidth`, `pathOptions` |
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
| `InternalNode<NodeType>` | system's node with `measured` and `internals` (`positionAbsolute`, `z`, `handleBounds`, `userNode`) |
| `Styles` | `Record<string, string \| number \| undefined \| null>` |
| `ClassValue` | `string \| undefined \| null` |
| `PanZoomInstance` | `@xyflow/system`'s pan/zoom instance (`store.panZoom`) |

Re-exported from `@xyflow/system`: `Connection`, `Viewport`, `XYPosition`, `Rect`, `NodeChange`, `EdgeChange`. The classes `NodeChangeset` and `EdgeChangeset` are exported as values (`changes.toArray()`, `changes.applyTo(nodes)`, `changes.getForNode(id)`, `changes.isEmpty()`, ...).
