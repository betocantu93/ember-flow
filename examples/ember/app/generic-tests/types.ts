import type { Edge, EmberFlowOptions, Node } from 'ember-xyflow';

/** Same shape as upstream's FlowConfig (examples/vue/src/app.d.ts). */
export interface FlowConfig {
  flowProps?: Omit<EmberFlowOptions, 'nodes' | 'edges'> & { nodes: Node[]; edges: Edge[] };
  panelProps?: Record<string, unknown>;
  backgroundProps?: Record<string, unknown>;
  controlsProps?: Record<string, unknown>;
  minimapProps?: Record<string, unknown>;
}

declare global {
  // the upstream configs use `satisfies FlowConfig` without importing it
  type FlowConfig = import('./types.ts').FlowConfig;
}
