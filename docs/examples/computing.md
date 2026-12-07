# Computing flow

Move a slider: the operators and the result update. Delete an edge (select it, <kbd>Backspace</kbd>) or wire the inputs differently: each operator takes one edge per input.

<EmberDemo name="computing" height="440px" />

Each node's value is a getter that walks the graph: numbers hold a value, operators combine what is wired into their `a` and `b` handles. Because the getter reads tracked state (`flow.edges`, `flow.getNode`), Glimmer re-renders exactly the values that depend on what changed. There is no effect to keep in sync.

<<< @/demos/computing.gts
