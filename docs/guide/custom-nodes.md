# Custom nodes

A custom node is any component. Register it under a type name in `@nodeTypes`, give nodes that `type`, and Ember Flow renders your component inside its node wrapper (which handles positioning, measuring and the `ember-flow__node` element).

<<< @/demos/custom-node.gts

<EmberDemo name="custom-node" height="260px" />

## NodeProps

Your component receives these args (type: `NodeProps<YourNode>`):

| Arg | Type | |
| --- | --- | --- |
| `@id` | `string` | node id |
| `@data` | `NodeType['data']` | the node's `data` |
| `@type` | `string \| undefined` | the node's `type` |
| `@selected`, `@dragging` | `boolean` | interaction state |
| `@draggable`, `@selectable`, `@deletable`, `@isConnectable` | `boolean` | the node's flag, or the flow-wide default |
| `@zIndex` | `number` | computed z-index |
| `@positionAbsoluteX`, `@positionAbsoluteY` | `number` | position in flow space, parents included |
| `@width`, `@height` | `number \| undefined` | measured or explicit size |
| `@parentId` | `string \| undefined` | parent node id, for sub-flows |
| `@sourcePosition`, `@targetPosition` | `Position \| undefined` | the node's handle positions |
| `@dragHandle` | `string \| undefined` | CSS selector of the drag handle |

Type the component with `NodeProps`, or use `NodeComponent<YourNode>` for the `@nodeTypes` value:

```ts
import type { Node, NodeProps, NodeComponent } from 'ember-flow';

type ColorNode = Node<{ color: string }, 'color'>;

class ColorPickerNode extends Component<{ Args: NodeProps<ColorNode> }> {}
const nodeTypes: Record<string, NodeComponent<any>> = { color: ColorPickerNode };
```

Template-only components work too:

```gts
import type { TOC } from '@ember/component/template-only';
import { Handle, Position, type NodeProps } from 'ember-flow';

const LabelNode: TOC<{ Args: NodeProps }> = <template>
  <Handle @type="target" @position={{Position.Top}} />
  {{@data.label}}
  <Handle @type="source" @position={{Position.Bottom}} />
</template>;
```

An unknown `type` falls back to the `default` node.

## Handles

`<Handle>` marks a point where edges attach. It reads its node id from context, so it only works inside a node component.

| Arg | Default | |
| --- | --- | --- |
| `@type` | `"source"` | `"source"` or `"target"` |
| `@position` | `Position.Top` | side of the node: `Position.Top`, `Right`, `Bottom`, `Left` |
| `@id` | `null` | needed when a node has more than one handle of the same type; edges pick it with `sourceHandle` / `targetHandle` |
| `@isConnectable` | the flow's `@nodesConnectable` | |
| `@isConnectableStart`, `@isConnectableEnd` | `true` | |

Handles render their block, and pass `...attributes` to their element, so they can be styled and positioned with CSS. Ember Flow measures handle positions from the DOM after render (as React Flow does), and edges are drawn between those points.

::: info Coming soon
Connecting by dragging from a handle or clicking two handles (`@onConnect`, `isValidConnection`, the connection line) lands with the connections milestone. Today handles are where edges attach, not yet where users create them.
:::

## Interactive content

Inputs, buttons and other controls inside a node should get the `nodrag` class (`@noDragClassName`), so pointer events on them do not drag the node, and `nopan` (`@noPanClassName`) so they do not pan the canvas. Add `nowheel` (`@noWheelClassName`) to scrollable content so the wheel scrolls it instead of zooming.

## Updating node data

Nodes are immutable, so a node changes its data by asking the owner of the nodes for a new node object. In the demo above, the owner passes an `onChange` callback in `data` (as React Flow's examples do), and replaces only the nodes that change. Because the flow is controlled, the new `@nodes` array is the only source of truth.

::: info Coming soon
`useEmberFlow(this).updateNodeData(id, data)` from inside the node, without a callback in `data`.
:::
