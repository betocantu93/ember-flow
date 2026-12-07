import BaseEdge from './base-edge.gts';
import EdgeText from './edge-text.gts';
import EdgeLabelRenderer from './edge-label-renderer.gts';
import { BezierEdge, SimpleBezierEdge, SmoothStepEdge, StepEdge, StraightEdge } from './path-edges.gts';
import type { EdgeTypes } from '../types.ts';

export { BaseEdge, BezierEdge, EdgeLabelRenderer, EdgeText, SimpleBezierEdge, SmoothStepEdge, StepEdge, StraightEdge };

export const builtinEdgeTypes: EdgeTypes = {
  default: BezierEdge,
  straight: StraightEdge,
  step: StepEdge,
  smoothstep: SmoothStepEdge,
  simplebezier: SimpleBezierEdge,
};
