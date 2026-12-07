import BaseEdge from './base-edge.gts';
import { BezierEdge, SmoothStepEdge, StepEdge, StraightEdge } from './path-edges.gts';
import type { EdgeTypes } from '../types.ts';

export { BaseEdge, BezierEdge, SmoothStepEdge, StepEdge, StraightEdge };

export const builtinEdgeTypes: EdgeTypes = {
  default: BezierEdge,
  straight: StraightEdge,
  step: StepEdge,
  smoothstep: SmoothStepEdge,
  // simplebezier lands in M3 (its path function is not in @xyflow/system)
  simplebezier: BezierEdge,
};
