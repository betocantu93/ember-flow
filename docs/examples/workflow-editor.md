# Workflow editor

Drag a step from the palette onto the canvas (or click it to drop it in the middle). Connect a step's right handle to another's left handle. Select a step or an edge and press <kbd>Backspace</kbd> to delete it.

<EmberDemo name="workflow-editor" height="520px" />

The flow manages its own nodes and edges (`@nodes` without `@onNodesChange`), so the palette adds steps through the store it gets from `@onInit`: `screenToFlowPosition` turns the drop point into flow coordinates, `addNodes` adds the step. The step cards live in a small shared file.

::: code-group

<<< @/demos/workflow-editor.gts

<<< @/demos/lib/workflow-node.gts

:::
