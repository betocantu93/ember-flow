# 1,000 nodes

xyflow's stress example: a grid of nodes, each row chained by edges, controlled through `@onNodesChange`. Switch sizes in the top-left corner.

<EmberDemo name="stress" height="520px" />

Pan and zoom don't re-render the graph: during a gesture the new transform goes straight to the viewport, background and minimap, and the tracked viewport is written once when the gesture ends. Dragging stays at 60fps too: each node, handle and edge binds its attributes through one modifier, so a frame checks one tag per element. [Performance](/guide/testing#performance) has the numbers and the trade-offs.

<<< @/demos/stress.gts
