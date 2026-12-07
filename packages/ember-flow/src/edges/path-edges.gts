import Component from '@glimmer/component';
import { getBezierPath, getSmoothStepPath, getStraightPath, Position } from '@xyflow/system';
import BaseEdge from './base-edge.gts';
import { getSimpleBezierPath } from '../utils/simple-bezier.ts';
import type { EdgeProps } from '../types.ts';

type PathArgs = EdgeProps & { curvature?: number; borderRadius?: number; offset?: number };
type Sig = { Args: PathArgs };

const option = (a: Partial<PathArgs>, key: 'curvature' | 'borderRadius' | 'offset') =>
  (a.pathOptions?.[key] as number | undefined) ?? a[key];

abstract class PathEdge extends Component<Sig> {
  abstract get path(): PathResult;

  <template>
    <BaseEdge
      @id={{@id}}
      @path={{this.d}}
      @labelX={{this.labelX}}
      @labelY={{this.labelY}}
      @label={{@label}}
      @labelStyle={{@labelStyle}}
      @labelShowBg={{@labelShowBg}}
      @labelBgStyle={{@labelBgStyle}}
      @labelBgPadding={{@labelBgPadding}}
      @labelBgBorderRadius={{@labelBgBorderRadius}}
      @style={{@style}}
      @markerStart={{@markerStart}}
      @markerEnd={{@markerEnd}}
      @interactionWidth={{@interactionWidth}}
    />
  </template>

  get d() {
    return this.path[0];
  }

  get labelX() {
    return this.path[1];
  }

  get labelY() {
    return this.path[2];
  }
}

/** Edge geometry a path function needs (a subset of EdgeProps). */
export type PathInput = Pick<
  PathArgs,
  'sourceX' | 'sourceY' | 'targetX' | 'targetY' | 'sourcePosition' | 'targetPosition' | 'pathOptions' | 'curvature' | 'borderRadius' | 'offset'
>;
export type PathResult = [path: string, labelX: number, labelY: number, ...rest: number[]];

export const bezierPath = (a: PathInput): PathResult =>
  getBezierPath({
    sourceX: a.sourceX,
    sourceY: a.sourceY,
    targetX: a.targetX,
    targetY: a.targetY,
    sourcePosition: a.sourcePosition ?? Position.Bottom,
    targetPosition: a.targetPosition ?? Position.Top,
    curvature: option(a, 'curvature'),
  });

export const straightPath = (a: PathInput): PathResult =>
  getStraightPath({ sourceX: a.sourceX, sourceY: a.sourceY, targetX: a.targetX, targetY: a.targetY });

export const smoothStepPath = (a: PathInput): PathResult =>
  getSmoothStepPath({
    sourceX: a.sourceX,
    sourceY: a.sourceY,
    targetX: a.targetX,
    targetY: a.targetY,
    sourcePosition: a.sourcePosition ?? Position.Bottom,
    targetPosition: a.targetPosition ?? Position.Top,
    borderRadius: option(a, 'borderRadius'),
    offset: option(a, 'offset'),
  });

export const stepPath = (a: PathInput): PathResult =>
  getSmoothStepPath({
    sourceX: a.sourceX,
    sourceY: a.sourceY,
    targetX: a.targetX,
    targetY: a.targetY,
    sourcePosition: a.sourcePosition ?? Position.Bottom,
    targetPosition: a.targetPosition ?? Position.Top,
    borderRadius: 0,
    offset: option(a, 'offset'),
  });

export const simpleBezierPath = (a: PathInput): PathResult =>
  getSimpleBezierPath({
    sourceX: a.sourceX,
    sourceY: a.sourceY,
    targetX: a.targetX,
    targetY: a.targetY,
    sourcePosition: a.sourcePosition ?? Position.Bottom,
    targetPosition: a.targetPosition ?? Position.Top,
  });

export class BezierEdge extends PathEdge {
  get path() {
    return bezierPath(this.args);
  }
}

export class StraightEdge extends PathEdge {
  get path() {
    return straightPath(this.args);
  }
}

export class SmoothStepEdge extends PathEdge {
  get path() {
    return smoothStepPath(this.args);
  }
}

export class StepEdge extends PathEdge {
  get path() {
    return stepPath(this.args);
  }
}

export class SimpleBezierEdge extends PathEdge {
  get path() {
    return simpleBezierPath(this.args);
  }
}

/**
 * The built-in edge components and their path functions. The edge wrapper draws an edge whose type
 * is one of these itself (no component), see EdgeWrapper#builtinPath.
 */
export const builtinPaths = new Map<unknown, (a: PathInput) => PathResult>([
  [BezierEdge, bezierPath],
  [StraightEdge, straightPath],
  [SmoothStepEdge, smoothStepPath],
  [StepEdge, stepPath],
  [SimpleBezierEdge, simpleBezierPath],
]);
