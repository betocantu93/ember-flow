import { EmberFlow, type Edge, type EmberFlowOptions, type Node } from 'ember-xyflow';

const nodes: Node[] = [
  { id: 'a', type: 'input', position: { x: 0, y: 0 }, data: { label: 'A' } },
  { id: 'b', position: { x: 150, y: 100 }, data: { label: 'B' } },
  { id: 'c', type: 'output', position: { x: 0, y: 200 }, data: { label: 'C' } },
];

const edges: Edge[] = [
  { id: 'a-b', source: 'a', target: 'b', animated: true },
  { id: 'b-c', source: 'b', target: 'c', type: 'smoothstep' },
];

// One object instead of many args: handy for config-driven flows. Explicit args win over @options.
const options: EmberFlowOptions = {
  fitView: true,
  fitViewOptions: { padding: '20%' },
  minZoom: 0.5,
  maxZoom: 1.5,
  // Scrolling pans instead of zooming; pinch (or Ctrl/Cmd + scroll) still zooms.
  zoomOnScroll: false,
  panOnScroll: true,
};

<template>
  <EmberFlow @nodes={{nodes}} @edges={{edges}} @options={{options}} />
</template>
