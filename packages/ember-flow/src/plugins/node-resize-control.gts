import Component from '@glimmer/component';
import { modifier } from 'ember-modifier';
import {
  evaluateAbsolutePosition,
  handleExpandParent,
  NodeChangeset,
  ResizeControlVariant,
  XYResizer,
  type ControlPosition,
  type DimensionChange,
  type NodeChange,
  type OnResize,
  type OnResizeEnd,
  type OnResizeStart,
  type PositionChange,
  type ResizeDragEvent,
  type ResizeParams,
  type ResizeParamsWithDirection,
  type ShouldResize,
  type Transform,
} from '@xyflow/system';
import liveTransform from '../modifiers/live-transform.ts';
import { consumeNodeId, consumeStore } from '../context.ts';
import type { Node, Styles } from '../types.ts';
import { classNames, styleString } from '../utils/style.ts';

export interface ResizeEvent<P = ResizeParams> {
  event: ResizeDragEvent;
  params: P;
}

export interface NodeResizeControlArgs {
  /** Defaults to the surrounding node. */
  nodeId?: string;
  /** Default `handle` (corner); `line` for an edge. */
  variant?: ResizeControlVariant | 'handle' | 'line';
  /** Default `bottom-right` for handles, `right` for lines. */
  position?: ControlPosition;
  color?: string;
  minWidth?: number;
  minHeight?: number;
  maxWidth?: number;
  maxHeight?: number;
  keepAspectRatio?: boolean;
  /** Only resize horizontally or vertically. */
  resizeDirection?: 'horizontal' | 'vertical';
  /** Keep handles from shrinking below their size when zooming out. Default true. */
  autoScale?: boolean;
  shouldResize?: ShouldResize;
  onResizeStart?: (event: ResizeEvent) => void;
  onResize?: (event: ResizeEvent<ResizeParamsWithDirection>) => void;
  onResizeEnd?: (event: ResizeEvent) => void;
}

export interface NodeResizeControlSignature {
  Element: HTMLDivElement;
  Args: NodeResizeControlArgs & { style?: Styles };
  Blocks: { default: [] };
}

/** One resize handle or line, driving `@xyflow/system`'s XYResizer (port of @xyflow/vue's ResizeControl). */
export default class NodeResizeControl extends Component<NodeResizeControlSignature> {
  store = consumeStore(this);
  contextNodeId = consumeNodeId(this);

  get nodeId() {
    return this.args.nodeId ?? this.contextNodeId;
  }

  get variant(): ResizeControlVariant {
    return (this.args.variant ?? ResizeControlVariant.Handle) as ResizeControlVariant;
  }

  get controlPosition(): ControlPosition {
    return this.args.position ?? (this.variant === ResizeControlVariant.Line ? 'right' : 'bottom-right');
  }

  get className() {
    return classNames('ember-flow__resize-control', ...this.controlPosition.split('-'), this.variant, this.store.noDragClassName);
  }

  get style() {
    const { color } = this.args;
    const colorProp = this.variant === ResizeControlVariant.Line ? 'borderColor' : 'backgroundColor';
    return styleString(this.args.style, {
      [colorProp]: color,
      scale: this.scaleFor(this.store.transform),
    });
  }

  scaleFor(transform: Transform) {
    const { autoScale = true } = this.args;
    return this.variant === ResizeControlVariant.Handle && autoScale ? `${Math.max(1 / transform[2], 1)}` : undefined;
  }

  /** The fast path (see `live-transform`). */
  applyTransform = (element: Element, transform: Transform) => {
    const scale = this.scaleFor(transform);
    if (scale) (element as HTMLElement).style.scale = scale;
  };

  #emit(changes: NodeChange[]) {
    if (!changes.length) return;
    this.store.triggerNodesChange(new NodeChangeset<Node>(changes as never));
  }

  resizer = modifier((element: HTMLDivElement, [nodeId, controlPosition]: [string | undefined, ControlPosition]) => {
    if (!nodeId) return;
    const { store } = this;
    const args = this.args;
    const instance = XYResizer({
      domNode: element,
      nodeId,
      getStoreItems: () => ({
        nodeLookup: store.systemNodeLookup,
        transform: store.liveTransform,
        snapGrid: store.snapGrid,
        snapToGrid: store.snapToGrid,
        nodeOrigin: store.nodeOrigin,
        paneDomNode: store.domNode,
      }),
      onChange: (changes, childChanges) => {
        const nodeChanges: NodeChange[] = [];
        const node = store.systemNodeLookup.get(nodeId);
        let nextX = changes.x;
        let nextY = changes.y;

        if (node?.expandParent && node.parentId) {
          const origin = node.origin ?? store.nodeOrigin;
          const width = changes.width ?? node.measured.width ?? 0;
          const height = changes.height ?? node.measured.height ?? 0;
          const child = {
            id: node.id,
            parentId: node.parentId,
            rect: {
              width,
              height,
              ...evaluateAbsolutePosition(
                { x: changes.x ?? node.position.x, y: changes.y ?? node.position.y },
                { width, height },
                node.parentId,
                store.systemNodeLookup,
                origin,
              ),
            },
          };
          nodeChanges.push(...(handleExpandParent([child], store.systemNodeLookup, store.systemParentLookup, store.nodeOrigin) as NodeChange[]));
          nextX = changes.x !== undefined ? Math.max(origin[0] * width, changes.x) : undefined;
          nextY = changes.y !== undefined ? Math.max(origin[1] * height, changes.y) : undefined;
        }

        if (nextX !== undefined || nextY !== undefined) {
          const position = { x: nextX ?? node?.position.x ?? 0, y: nextY ?? node?.position.y ?? 0 };
          nodeChanges.push({ id: nodeId, type: 'position', position, positionAbsolute: position } as PositionChange);
        }

        if (changes.width !== undefined || changes.height !== undefined) {
          const direction = this.args.resizeDirection;
          nodeChanges.push({
            id: nodeId,
            type: 'dimensions',
            setAttributes: !direction ? true : direction === 'horizontal' ? 'width' : 'height',
            resizing: true,
            dimensions: { width: changes.width ?? 0, height: changes.height ?? 0 },
          } as DimensionChange);
        }

        for (const child of childChanges) {
          nodeChanges.push({ id: child.id, type: 'position', position: child.position, positionAbsolute: child.position } as PositionChange);
        }
        this.#emit(nodeChanges);
      },
      onEnd: ({ width, height }) => {
        this.#emit([{ id: nodeId, type: 'dimensions', resizing: false, dimensions: { width, height } } as DimensionChange]);
      },
    });

    const onResizeStart: OnResizeStart = (event, params) => this.args.onResizeStart?.({ event, params });
    const onResize: OnResize = (event, params) => this.args.onResize?.({ event, params });
    const onResizeEnd: OnResizeEnd = (event, params) => this.args.onResizeEnd?.({ event, params });
    instance.update({
      controlPosition,
      boundaries: {
        minWidth: args.minWidth ?? 10,
        minHeight: args.minHeight ?? 10,
        maxWidth: args.maxWidth ?? Number.MAX_VALUE,
        maxHeight: args.maxHeight ?? Number.MAX_VALUE,
      },
      keepAspectRatio: Boolean(args.keepAspectRatio),
      resizeDirection: args.resizeDirection,
      onResizeStart,
      onResize,
      onResizeEnd,
      shouldResize: args.shouldResize,
    });

    return () => instance.destroy();
  });

  <template>
    <div
      class={{this.className}}
      style={{this.style}}
      {{this.resizer this.nodeId this.controlPosition}}
      {{liveTransform this.store this.applyTransform}}
      ...attributes
    >
      {{yield}}
    </div>
  </template>
}
