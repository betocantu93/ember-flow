import Component from '@glimmer/component';
import { getBezierPath, getSmoothStepPath, getStraightPath, Position } from '@xyflow/system';
import BaseEdge from './base-edge.gts';
import { getSimpleBezierPath } from '../utils/simple-bezier.ts';
import type { EdgeProps } from '../types.ts';

type PathArgs = EdgeProps & { curvature?: number; borderRadius?: number; offset?: number };
type Sig = { Args: PathArgs };

const option = (a: PathArgs, key: 'curvature' | 'borderRadius' | 'offset') =>
  (a.pathOptions?.[key] as number | undefined) ?? a[key];

abstract class PathEdge extends Component<Sig> {
  abstract get path(): [path: string, labelX: number, labelY: number, ...rest: number[]];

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

export class BezierEdge extends PathEdge {
  get path() {
    const a = this.args;
    return getBezierPath({
      sourceX: a.sourceX,
      sourceY: a.sourceY,
      targetX: a.targetX,
      targetY: a.targetY,
      sourcePosition: a.sourcePosition ?? Position.Bottom,
      targetPosition: a.targetPosition ?? Position.Top,
      curvature: option(a, 'curvature'),
    });
  }
}

export class StraightEdge extends PathEdge {
  get path() {
    const a = this.args;
    return getStraightPath({ sourceX: a.sourceX, sourceY: a.sourceY, targetX: a.targetX, targetY: a.targetY });
  }
}

export class SmoothStepEdge extends PathEdge {
  get path() {
    const a = this.args;
    return getSmoothStepPath({
      sourceX: a.sourceX,
      sourceY: a.sourceY,
      targetX: a.targetX,
      targetY: a.targetY,
      sourcePosition: a.sourcePosition ?? Position.Bottom,
      targetPosition: a.targetPosition ?? Position.Top,
      borderRadius: option(a, 'borderRadius'),
      offset: option(a, 'offset'),
    });
  }
}

export class StepEdge extends PathEdge {
  get path() {
    const a = this.args;
    return getSmoothStepPath({
      sourceX: a.sourceX,
      sourceY: a.sourceY,
      targetX: a.targetX,
      targetY: a.targetY,
      sourcePosition: a.sourcePosition ?? Position.Bottom,
      targetPosition: a.targetPosition ?? Position.Top,
      borderRadius: 0,
      offset: option(a, 'offset'),
    });
  }
}

export class SimpleBezierEdge extends PathEdge {
  get path() {
    const a = this.args;
    return getSimpleBezierPath({
      sourceX: a.sourceX,
      sourceY: a.sourceY,
      targetX: a.targetX,
      targetY: a.targetY,
      sourcePosition: a.sourcePosition ?? Position.Bottom,
      targetPosition: a.targetPosition ?? Position.Top,
    });
  }
}
