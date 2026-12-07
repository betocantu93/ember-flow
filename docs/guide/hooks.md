# Hooks

Hooks let a component rendered inside a flow (a custom node, a custom edge, a plugin, anything in `<EmberFlow>`'s block) reach the flow without passing it down. They are plain functions that take the component as their first argument. Template-only components use [`<FlowContext as |ctx|>`](/api/ember-flow#flowcontext) instead.

```gts
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { Handle, Position, useEmberFlow, useNodeConnections, type Node, type NodeProps } from 'ember-xyflow';

class CounterNode extends Component<{ Args: NodeProps<Node<{ label: string }>> }> {
  flow = useEmberFlow(this);
  incoming = useNodeConnections(this, { handleType: 'target' });

  rename = () => this.flow.updateNodeData(this.args.id, { label: 'Renamed' });

  <template>
    <Handle @type="target" @position={{Position.Top}} />
    {{@data.label}} ({{this.incoming.current.length}} incoming)
    <button type="button" class="nodrag" {{on "click" this.rename}}>Rename</button>
    <Handle @type="source" @position={{Position.Bottom}} />
  </template>
}
```

## Rules

- Call them in class field initializers (or the constructor) of a component rendered **inside** `<EmberFlow>`: a node, an edge, or the flow's block. They read component context, so they throw when there is no flow above the component.
- A hook that returns a value that changes returns a **box**: `{ current }`. Store the box in a field and read `.current` in templates and getters. Reads are tracked, so only what reads `.current` re-renders.
- Hooks that subscribe (`useKeyPress`, `useOnViewportChange`, `useOnSelectionChange`) unsubscribe when the component is destroyed.

The component that renders `<EmberFlow>` is outside the flow, so it can't use hooks. It gets the same instance from the block: `<EmberFlow as |flow|>`. To use hooks in components beside the flow (a sidebar, a toolbar), wrap them and the flow in [`<EmberFlowProvider>`](/api/ember-flow#emberflowprovider).

## Reference

| Hook | Returns | |
| --- | --- | --- |
| `useEmberFlow(this)` | `FlowStore` | the flow instance: [every method](/api/store) (`fitView`, `getNodes`, `updateNodeData`, `deleteElements`, `screenToFlowPosition`, ...) |
| `useStore(this)` | `FlowStore` | the same object; use it to read [state fields](/api/store#state) in getters |
| `useNodeId(this)` | `string \| undefined` | id of the node this component is rendered in |
| `useEdgeId(this)` | `string \| undefined` | id of the edge this component is rendered in |
| `useNodes(this)` | `Box<Node[]>` | all nodes |
| `useEdges(this)` | `Box<Edge[]>` | all edges |
| `useViewport(this)` | `Box<Viewport>` | `{ x, y, zoom }`, live during pan and zoom (it turns off the [pan fast path](/guide/testing#performance)) |
| `useNode(this, id?)` | `Box<Node \| undefined>` | one node; defaults to the surrounding node |
| `useInternalNode(this, id?)` | `Box<InternalNode \| undefined>` | one node with `measured` and `internals.positionAbsolute` |
| `useEdge(this, id?)` | `Box<Edge \| undefined>` | one edge; defaults to the surrounding edge |
| `useNodesData(this, id)` | `Box<{ id, type, data } \| null>` | one node's data; stays the same object while the data is unchanged |
| `useNodesData(this, ids)` | `Box<{ id, type, data }[]>` | several nodes' data |
| `useConnection(this)` | `Box<ConnectionState>` | the connection being dragged: `inProgress`, `fromNode`, `fromHandle`, `toNode`, `toHandle`, `isValid`, ... |
| `useNodesInitialized(this, { includeHiddenNodes? })` | `Box<boolean>` | every node (and its handles) has been measured |
| `useUpdateNodeInternals(this)` | `(ids?) => void` | re-measure nodes after their handles changed; without ids, the surrounding node |
| `useKeyPress(this, keyCode, options?)` | `Box<boolean>` | whether a key or combination (`"Shift"`, `"Meta+s"`, `["a", "b"]`) is pressed |
| `useNodeConnections(this, options?)` | `Box<NodeConnection[]>` | connections of a node; options: `id`, `handleType`, `handleId`, `onConnect`, `onDisconnect` |
| `useHandleConnections(this, { type, id?, nodeId? })` | `Box<NodeConnection[]>` | deprecated; use `useNodeConnections` |
| `useOnViewportChange(this, { onStart?, onChange?, onEnd? })` | `void` | call back with the `Viewport` while it moves |
| `useOnSelectionChange(this, { onChange })` | `void` | call back with `{ nodes, edges }` when the selection changes |

## Examples

Show the zoom level in the flow's block:

```gts
import Component from '@glimmer/component';
import { EmberFlow, useViewport, type Node } from 'ember-xyflow';

const nodes: Node[] = [{ id: '1', position: { x: 0, y: 0 }, data: { label: 'Node' } }];

class ZoomLabel extends Component {
  viewport = useViewport(this);

  get percent() {
    return Math.round(this.viewport.current.zoom * 100);
  }

  <template>{{this.percent}}%</template>
}

<template>
  <EmberFlow @nodes={{nodes}}>
    <ZoomLabel />
  </EmberFlow>
</template>
```

A node that shows the data of the nodes connected to it:

```gts
class SumNode extends Component<{ Args: NodeProps }> {
  incoming = useNodeConnections(this, { handleType: 'target' });

  get sourceIds() {
    return this.incoming.current.map((connection) => connection.source);
  }

  // a new box when the ids change; the box itself keeps the data's identity stable
  @cached
  get sources() {
    return useNodesData<Node<{ value: number }>>(this, this.sourceIds);
  }

  get sum() {
    return this.sources.current.reduce((total, node) => total + node.data.value, 0);
  }

  <template>
    <Handle @type="target" @position={{Position.Left}} />
    Sum: {{this.sum}}
  </template>
}
```

Re-measure a node after its handles moved or were removed. A handle added to a measured node is measured on its own; a handle that moves (its `@position` or its CSS changed) needs this:

```ts
updateNodeInternals = useUpdateNodeInternals(this);

rotate = () => {
  this.rotated = !this.rotated; // the template moves the handles
  this.updateNodeInternals(); // the surrounding node
};
```
