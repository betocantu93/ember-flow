# Mind map

Drag from the bottom handle of any idea and let go on empty canvas: a new idea appears there, connected. Click a label to edit it.

<EmberDemo name="mind-map" height="440px" />

`@onConnectEnd` fires when a connection drag ends, with the `connectionState`: if it did not end on a handle (`isValid` is `false`), the example adds a node at the pointer with `screenToFlowPosition` and connects it to `connectionState.fromNode`.

<<< @/demos/mind-map.gts
