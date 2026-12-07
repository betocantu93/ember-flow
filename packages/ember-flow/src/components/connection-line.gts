import Component from '@glimmer/component';
import {
  ConnectionLineType,
  ConnectionMode,
  getBezierPath,
  getConnectionStatus,
  getHandlePosition,
  getMarkerId,
  getSmoothStepPath,
  oppositePosition,
  pointToRendererPoint,
  Position,
  type HandleBounds,
} from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';
import type { ConnectionLineComponentProps } from '../types.ts';
import { getSimpleBezierPath } from '../utils/simple-bezier.ts';
import { classNames, styleString } from '../utils/style.ts';

/** The line drawn while dragging a connection (port of @xyflow/vue's ConnectionLine). */
export default class ConnectionLine extends Component<{ Args: { store: FlowStore } }> {
  get line(): (ConnectionLineComponentProps & { d: string }) | null {
    const { store } = this.args;
    const conn = store.connection;
    if (!conn.inProgress) return null;
    const fromNode = store.nodeLookup.get(conn.fromHandle.nodeId);
    if (!fromNode) return null;

    const handleType = conn.fromHandle.type;
    const bounds = fromNode.internals.handleBounds;
    let handleBounds = bounds?.[handleType] ?? [];
    if (store.connectionMode === ConnectionMode.Loose) {
      handleBounds = [...handleBounds, ...(bounds?.[handleType === 'source' ? 'target' : 'source'] ?? [])];
    }
    const startId = conn.fromHandle.id;
    const fromHandle = (startId ? handleBounds.find((b) => b.id === startId) : handleBounds[0]) ?? null;
    const fromPosition = fromHandle?.position ?? Position.Top;
    const { x: fromX, y: fromY } = getHandlePosition(fromNode, fromHandle, fromPosition, true);

    const toNode = conn.toHandle ? (store.nodeLookup.get(conn.toHandle.nodeId) ?? null) : null;
    let toHandle: HandleBounds | null = null;
    if (toNode) {
      const candidates =
        store.connectionMode === ConnectionMode.Strict
          ? (toNode.internals.handleBounds?.[handleType === 'source' ? 'target' : 'source'] ?? [])
          : [...(toNode.internals.handleBounds?.source ?? []), ...(toNode.internals.handleBounds?.target ?? [])];
      toHandle = candidates.find((b) => b.id === conn.toHandle?.id) ?? null;
    }
    const toPosition = conn.toHandle?.position ?? oppositePosition[fromPosition];
    const pointer = conn.pointer
      ? pointToRendererPoint(conn.pointer, store.transform)
      : { x: Number.NaN, y: Number.NaN };
    const { x: toX, y: toY } = toHandle && toNode ? getHandlePosition(toNode, toHandle, toPosition, true) : pointer;

    const type = store.connectionLineOptions?.type ?? store.connectionLineType ?? ConnectionLineType.Bezier;
    const params = { sourceX: fromX, sourceY: fromY, sourcePosition: fromPosition, targetX: toX, targetY: toY, targetPosition: toPosition };
    let d: string;
    if (type === ConnectionLineType.Bezier) [d] = getBezierPath(params);
    else if (type === ConnectionLineType.Step) [d] = getSmoothStepPath({ ...params, borderRadius: 0 });
    else if (type === ConnectionLineType.SmoothStep) [d] = getSmoothStepPath(params);
    else if (type === ConnectionLineType.SimpleBezier) [d] = getSimpleBezierPath(params);
    else d = `M${fromX},${fromY} ${toX},${toY}`;

    const options = store.connectionLineOptions;
    return {
      d,
      fromX,
      fromY,
      fromPosition,
      toX,
      toY,
      toPosition,
      fromNode,
      fromHandle,
      toNode,
      toHandle,
      markerStart: options?.markerStart ? `url(#${getMarkerId(options.markerStart, store.id)})` : undefined,
      markerEnd: options?.markerEnd ? `url(#${getMarkerId(options.markerEnd, store.id)})` : undefined,
      connectionStatus: getConnectionStatus(conn.isValid),
      connectionLineType: type,
      connectionLineStyle: options?.style ?? store.connectionLineStyle,
      pointer,
    };
  }

  get groupClass() {
    return classNames('ember-flow__connection', this.line?.connectionStatus);
  }

  get pathClass() {
    return classNames(this.args.store.connectionLineOptions?.class, 'ember-flow__connection-path');
  }

  get pathStyle() {
    const style = this.line?.connectionLineStyle;
    return style ? styleString(style) : undefined;
  }

  <template>
    {{#let this.line as |line|}}
      {{#if line}}
        <svg class="ember-flow__edges ember-flow__connectionline ember-flow__container">
          <g class={{this.groupClass}}>
            {{#if @store.connectionLineComponent}}
              <@store.connectionLineComponent
                @fromX={{line.fromX}}
                @fromY={{line.fromY}}
                @fromPosition={{line.fromPosition}}
                @toX={{line.toX}}
                @toY={{line.toY}}
                @toPosition={{line.toPosition}}
                @fromNode={{line.fromNode}}
                @fromHandle={{line.fromHandle}}
                @toNode={{line.toNode}}
                @toHandle={{line.toHandle}}
                @markerStart={{line.markerStart}}
                @markerEnd={{line.markerEnd}}
                @connectionStatus={{line.connectionStatus}}
                @connectionLineType={{line.connectionLineType}}
                @connectionLineStyle={{line.connectionLineStyle}}
                @pointer={{line.pointer}}
              />
            {{else}}
              <path
                d={{line.d}}
                fill="none"
                class={{this.pathClass}}
                style={{this.pathStyle}}
                marker-end={{line.markerEnd}}
                marker-start={{line.markerStart}}
              />
            {{/if}}
          </g>
        </svg>
      {{/if}}
    {{/let}}
  </template>
}
