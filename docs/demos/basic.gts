import { EmberFlow, type Edge, type Node } from 'ember-xyflow';

const nodes: Node[] = [
  { id: '1', type: 'input', position: { x: 0, y: 0 }, data: { label: 'Input' } },
  { id: '2', position: { x: -100, y: 100 }, data: { label: 'Default' } },
  { id: '3', position: { x: 100, y: 100 }, data: { label: 'Default' } },
  { id: '4', type: 'output', position: { x: 0, y: 200 }, data: { label: 'Output' } },
];

const edges: Edge[] = [
  { id: 'e1-2', source: '1', target: '2' },
  { id: 'e1-3', source: '1', target: '3', type: 'smoothstep' },
  { id: 'e2-4', source: '2', target: '4', type: 'step' },
  { id: 'e3-4', source: '3', target: '4', type: 'straight' },
];

<template>
  <EmberFlow @nodes={{nodes}} @edges={{edges}} @fitView={{true}} />
</template>
