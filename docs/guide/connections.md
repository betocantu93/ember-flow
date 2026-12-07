# Connections

Users create edges by dragging from one handle to another, or by clicking two handles. You decide which connections are valid, how the line looks while dragging, and whether existing edges can be moved to other handles.

<EmberDemo name="connections" height="340px" />

<<< @/demos/connections.gts

## Creating edges

A finished connection calls `@onConnect` with a `Connection`: `{ source, target, sourceHandle, targetHandle }`. Nothing is added until you add it. `addEdge(connection, edges)` returns a new array with the edge (and an id), and skips a connection that already exists.

```gts
onConnect = (connection: Connection) => (this.edges = addEdge(connection, this.edges));

<template>
  <EmberFlow @nodes={{this.nodes}} @edges={{this.edges}} @onConnect={{this.onConnect}} />
</template>
```

In a managed flow you can call `flow.addEdges(edge)` instead.

- **Drag:** press on a handle, drop on another. The drop target is the closest handle within `@connectionRadius` (20px) of the pointer. `@connectionDragThreshold` (1px) is how far the pointer moves before a drag starts.
- **Click:** click a handle, then click another. Turn it off with <code v-pre>@connectOnClick={{false}}</code>.
- `@connectionMode`: `"strict"` (default) connects a source handle only to a target handle; `"loose"` allows source to source. Use `ConnectionMode.Strict` / `ConnectionMode.Loose`.
- `@autoPanOnConnect` (default `true`) pans while dragging near the edge of the pane.
- `@nodesConnectable` (default `true`) turns connecting off for the whole flow; `connectable: false` turns it off for one node. Custom nodes receive the result as `@isConnectable`: pass it on to their handles (<code v-pre>@isConnectable={{@isConnectable}}</code>), as the built-in nodes do.

Events: `@onConnectStart` (`{ event, nodeId, handleId, handleType }`), `@onConnectEnd` (`{ event, connectionState }`) and, for clicks, `@onClickConnectStart` / `@onClickConnectEnd` with the same payloads. `connectionState.isValid` and `connectionState.toNode` tell you where a drag ended; a drop on the empty pane is the place to create a new node.

## Handles

`<Handle>` goes inside a [custom node](/guide/custom-nodes#handles).

| Arg | Default | |
| --- | --- | --- |
| `@type` | `"source"` | `"source"` or `"target"` |
| `@position` | `Position.Top` | side of the node |
| `@id` | `null` | needed when a node has several handles of one type |
| `@isConnectable` | `@nodesConnectable` | `true`, `false`, `"single"` (at most one edge), a number (at most that many edges), or `(node, connectedEdges) => boolean` |
| `@isConnectableStart` | `true` | a connection can start here |
| `@isConnectableEnd` | `true` | a connection can end here |
| `@isValidConnection` | | validation for connections that start at this handle; replaces the flow's |
| `@onConnect`, `@onDisconnect` | | called with the `NodeConnection[]` that were added to or removed from this handle |

While a connection is in progress, handles get classes you can style: `connectingfrom`, `connectingto`, `valid`, and `connectionindicator` on handles that can take the connection.

## Validation

`@isValidConnection` gets the `Connection` and returns a boolean. Invalid targets don't snap, and the drop does not call `@onConnect`.

```ts
// only connect to nodes of type "mixer", never to the same node
isValidConnection = (connection: Connection | Edge) =>
  connection.source !== connection.target && this.nodes.find((n) => n.id === connection.target)?.type === 'mixer';
```

A handle's own `@isValidConnection` replaces the flow-wide one for connections that start at that handle.

## The connection line

The line drawn while dragging:

| Arg | |
| --- | --- |
| `@connectionLineType` | `ConnectionLineType.Bezier` (default), `Straight`, `Step`, `SmoothStep`, `SimpleBezier` |
| `@connectionLineStyle` | style object for the path |
| `@connectionLineOptions` | Vue Flow's form: `{ type, style, class, markerStart, markerEnd }` |
| `@connectionLineComponent` | your own component, rendered inside the line's `<g>` |

A custom connection line receives `ConnectionLineComponentProps`: `@fromX`, `@fromY`, `@fromPosition`, `@toX`, `@toY`, `@toPosition`, `@fromNode`, `@fromHandle`, `@toNode`, `@toHandle`, `@connectionStatus` (`"valid"`, `"invalid"` or `null`), `@pointer` and the style args.

```gts
import Component from '@glimmer/component';
import type { ConnectionLineComponentProps } from 'ember-xyflow';

class DashedLine extends Component<{ Args: ConnectionLineComponentProps }> {
  get path() {
    return `M${this.args.fromX},${this.args.fromY} L${this.args.toX},${this.args.toY}`;
  }

  <template>
    <path fill="none" stroke="#f5a524" stroke-dasharray="5 5" d={{this.path}} />
  </template>
}
```

Pass the class itself: <code v-pre>@connectionLineComponent={{DashedLine}}</code>.

## Reconnecting edges

Pass any of `@onReconnect`, `@onReconnectStart` or `@onReconnectEnd` and each edge gets a grab area at both ends (`@reconnectRadius`, default 10px). Drag an end onto another handle to move the edge.

```gts
onReconnect = ({ edge, connection }: { edge: Edge; connection: Connection }) => {
  this.edges = reconnectEdge(edge, connection, this.edges);
};
```

- `@onReconnectStart`: `{ event, edge, handleType }`.
- `@onReconnect`: `{ event, edge, connection }`, on a valid drop.
- `@onReconnectEnd`: `{ event, edge, handleType, connectionState }`, always. If `@onReconnect` did not run, the edge was dropped on nothing; delete it here for "drag off to remove".
- `@edgesReconnectable` (default `true`) and `reconnectable` per edge (`true`, `false`, `"source"` or `"target"`) choose which ends can move.

## Reading connections

- `useNodeConnections(this, { handleType, handleId })` inside a node returns a box with the node's connections. See [Hooks](/guide/hooks).
- `useConnection(this)` returns the connection in progress (`inProgress`, `fromNode`, `fromHandle`, `toNode`, `isValid`, ...).
- `flow.getNodeConnections({ nodeId, type, handleId })` reads them from the store.
- `getIncomers`, `getOutgoers` and `getConnectedEdges` work on your own node and edge arrays.
