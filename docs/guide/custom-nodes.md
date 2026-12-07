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
import type { Node, NodeProps, NodeComponent } from 'ember-xyflow';

type ColorNode = Node<{ color: string }, 'color'>;

class ColorPickerNode extends Component<{ Args: NodeProps<ColorNode> }> {}
const nodeTypes: Record<string, NodeComponent<any>> = { color: ColorPickerNode };
```

Template-only components work too:

```gts
import type { TOC } from '@ember/component/template-only';
import { Handle, Position, type Node, type NodeProps } from 'ember-xyflow';

const LabelNode: TOC<{ Args: NodeProps<Node<{ label: string }>> }> = <template>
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
| `@isConnectable` | the flow's `@nodesConnectable` | `true`, `false`, `"single"`, a maximum number of edges, or a function; pass the node's <code v-pre>@isConnectable={{@isConnectable}}</code> to respect its `connectable` field |
| `@isConnectableStart`, `@isConnectableEnd` | `true` | whether a connection can start or end here |
| `@isValidConnection` | the flow's | validation for connections that start here |
| `@onConnect`, `@onDisconnect` | | called with the connections added to or removed from this handle |

Handles render their block, and pass `...attributes` to their element, so they can be styled and positioned with CSS. Ember Flow measures handle positions from the DOM after render (as React Flow does), and edges are drawn between those points.

Users drag from a handle to another, or click two handles, to create an edge. See [Connections](/guide/connections) for `@onConnect`, validation and the connection line.

## Interactive content

Inputs, buttons and other controls inside a node should get the `nodrag` class (`@noDragClassName`), so pointer events on them do not drag the node, and `nopan` (`@noPanClassName`) so they do not pan the canvas. Add `nowheel` (`@noWheelClassName`) to scrollable content so the wheel scrolls it instead of zooming.

## Updating node data

Nodes are immutable, so a node changes its data by asking the owner of the nodes for a new node object. In the demo above, the owner passes an `onChange` callback in `data` (as React Flow's examples do), and replaces only the nodes that change. Because the flow is controlled, the new `@nodes` array is the only source of truth.

Without a callback in `data`, the node can ask the flow instead. `updateNodeData` merges into the node's `data`; in a controlled flow it arrives in `@onNodesChange` as a `replace` change, in a managed flow the store applies it.

```gts
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { useEmberFlow, type Node, type NodeProps } from 'ember-xyflow';

class TextNode extends Component<{ Args: NodeProps<Node<{ text: string }>> }> {
  flow = useEmberFlow(this);

  onInput = (event: Event) =>
    this.flow.updateNodeData(this.args.id, { text: (event.target as HTMLInputElement).value });

  <template>
    <input class="nodrag" value={{@data.text}} {{on "input" this.onInput}} />
  </template>
}
```

See [Hooks](/guide/hooks) for the rest (`useNodeConnections`, `useNodesData`, `useUpdateNodeInternals`, ...).

## Toolbars and resizing

`NodeToolbar` and `NodeResizer` go inside a node component and find their node through context. See [Plugins](/guide/plugins#nodetoolbar).
