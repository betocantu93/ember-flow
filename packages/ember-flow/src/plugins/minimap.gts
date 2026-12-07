import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { modifier } from 'ember-modifier';
import type { ComponentLike } from '@glint/template';
import {
  getBoundsOfRects,
  getConnectedEdges,
  getNodeDimensions,
  isNumeric,
  XYMinimap,
  type PanelPosition,
  type PanZoomInstance,
  type Rect,
  type Transform,
  type XYMinimapInstance,
  type XYPosition,
} from '@xyflow/system';
import { consumeStore } from '../context.ts';
import type { Edge, InternalNode, Node } from '../types.ts';
import { classNames, styleString } from '../utils/style.ts';
import { trackedValues } from '../utils/tracked.ts';
import liveTransform from '../modifiers/live-transform.ts';
import Panel from './panel.gts';

export type MiniMapNodeFunc = (node: InternalNode) => string | undefined;
type ShapeRendering = 'auto' | 'optimizeSpeed' | 'crispEdges' | 'geometricPrecision';

/** Args a custom `@nodeComponent` receives (React Flow's MiniMapNodeProps). */
export interface MiniMapNodeProps {
  id: string;
  x: number;
  y: number;
  width: number;
  height: number;
  borderRadius: number;
  className: string;
  color?: string;
  shapeRendering: ShapeRendering;
  strokeColor?: string;
  strokeWidth?: number;
  selected: boolean;
}

export interface MiniMapNodeEvent {
  event: MouseEvent;
  node: Node;
  connectedEdges: Edge[];
}

export interface MiniMapSignature {
  Element: HTMLDivElement;
  Args: {
    width?: number;
    height?: number;
    nodeColor?: string | MiniMapNodeFunc;
    nodeStrokeColor?: string | MiniMapNodeFunc;
    nodeClassName?: string | MiniMapNodeFunc;
    nodeBorderRadius?: number;
    nodeStrokeWidth?: number;
    nodeComponent?: ComponentLike<{ Args: MiniMapNodeProps }>;
    bgColor?: string;
    maskColor?: string;
    maskStrokeColor?: string;
    maskStrokeWidth?: number;
    maskBorderRadius?: number;
    /** Default `bottom-right`. */
    position?: PanelPosition;
    pannable?: boolean;
    zoomable?: boolean;
    ariaLabel?: string | null;
    inversePan?: boolean;
    zoomStep?: number;
    offsetScale?: number;
    onClick?: (params: { event: MouseEvent; position: XYPosition }) => void;
    onNodeClick?: (params: MiniMapNodeEvent) => void;
    onNodeDoubleClick?: (params: MiniMapNodeEvent) => void;
    onNodeMouseEnter?: (params: MiniMapNodeEvent) => void;
    onNodeMouseMove?: (params: MiniMapNodeEvent) => void;
    onNodeMouseLeave?: (params: MiniMapNodeEvent) => void;
  };
}

const DEFAULT_WIDTH = 200;
const DEFAULT_HEIGHT = 150;

const toFunc = (attr: string | MiniMapNodeFunc | undefined): MiniMapNodeFunc =>
  typeof attr === 'function' ? attr : () => attr;

interface MiniNode {
  node: InternalNode;
  x: number;
  y: number;
  width: number;
  height: number;
  className: string;
  color?: string;
  strokeColor?: string;
  fill?: string;
}

/** An overview of the flow with the visible area masked (port of @xyflow/vue's MiniMap). */
export default class MiniMap extends Component<MiniMapSignature> {
  store = consumeStore(this);
  #instance: XYMinimapInstance | null = null;

  shapeRendering: ShapeRendering =
    typeof window === 'undefined' || !!(window as { chrome?: unknown }).chrome ? 'crispEdges' : 'geometricPrecision';

  get elementWidth() {
    return this.args.width ?? DEFAULT_WIDTH;
  }

  get elementHeight() {
    return this.args.height ?? DEFAULT_HEIGHT;
  }

  get borderRadius() {
    return this.args.nodeBorderRadius ?? 5;
  }

  get label() {
    return this.args.ariaLabel ?? this.store.ariaLabelConfig['minimap.ariaLabel'];
  }

  get titleId() {
    return `ember-flow__minimap-${this.store.id}`;
  }

  @cached
  get nodes(): MiniNode[] {
    const colorFn = toFunc(this.args.nodeColor);
    const strokeFn = toFunc(this.args.nodeStrokeColor);
    const classFn = toFunc(this.args.nodeClassName);
    const out: MiniNode[] = [];
    for (const node of trackedValues(this.store.nodeLookup)) {
      const { width, height } = getNodeDimensions(node);
      if (node.hidden || width === 0 || height === 0) continue;
      const internal = node as InternalNode;
      const style = (node.style ?? {}) as Record<string, string | undefined>;
      const color = colorFn(internal);
      out.push({
        node: internal,
        x: node.internals.positionAbsolute.x,
        y: node.internals.positionAbsolute.y,
        width,
        height,
        className: classNames('ember-flow__minimap-node', classFn(internal), {
          selected: node.selected,
          dragging: node.dragging,
        }),
        color,
        strokeColor: strokeFn(internal),
        fill: color || style['background'] || style['backgroundColor'],
      });
    }
    return out;
  }

  @cached
  get nodesBounds(): Rect {
    return this.store.getNodesBounds(this.store.nodes.filter((node) => !node.hidden));
  }

  /** Everything that follows from the viewport: the view box, the mask, the scale. */
  geometryFor([x, y, zoom]: Transform) {
    const viewBB: Rect = { x: -x / zoom, y: -y / zoom, width: this.store.width / zoom, height: this.store.height / zoom };
    const boundingRect = this.store.nodes.length ? getBoundsOfRects(this.nodesBounds, viewBB) : viewBB;
    const viewScale = Math.max(boundingRect.width / this.elementWidth, boundingRect.height / this.elementHeight);
    const viewWidth = viewScale * this.elementWidth;
    const viewHeight = viewScale * this.elementHeight;
    const offset = (this.args.offsetScale ?? 5) * viewScale;
    const v = {
      offset,
      x: boundingRect.x - (viewWidth - boundingRect.width) / 2 - offset,
      y: boundingRect.y - (viewHeight - boundingRect.height) / 2 - offset,
      width: viewWidth + offset * 2,
      height: viewHeight + offset * 2,
    };
    const bb = viewBB;
    const r = this.args.maskBorderRadius ?? 0;
    const maskPath =
      !isNumeric(v.x) || !isNumeric(v.y)
        ? ''
        : `M${v.x - v.offset},${v.y - v.offset}h${v.width + v.offset * 2}v${v.height + v.offset * 2}h${-v.width - v.offset * 2}z
      M${bb.x + r},${bb.y}h${bb.width - 2 * r}a${r},${r} 0 0 1 ${r},${r}v${bb.height - 2 * r}a${r},${r} 0 0 1 -${r},${r}
      h${-(bb.width - 2 * r)}a${r},${r} 0 0 1 -${r},-${r}v${-(bb.height - 2 * r)}a${r},${r} 0 0 1 ${r},-${r}z`;
    return { viewScale, viewBoxAttr: [v.x, v.y, v.width, v.height].join(' '), maskPath };
  }

  @cached
  get geometry() {
    return this.geometryFor(this.store.transform);
  }

  get viewScale() {
    return this.geometry.viewScale;
  }

  get viewBoxAttr() {
    return this.geometry.viewBoxAttr;
  }

  get maskPath() {
    return this.geometry.maskPath;
  }

  /** The fast path (see `live-transform`): view box, mask and mask stroke width, set directly. */
  applyTransform = (svg: Element, transform: Transform) => {
    const g = this.geometryFor(transform);
    svg.setAttribute('viewBox', g.viewBoxAttr);
    svg.querySelector('.ember-flow__minimap-mask')?.setAttribute('d', g.maskPath);
    const { maskStrokeWidth } = this.args;
    if (typeof maskStrokeWidth === 'number') {
      svg.parentElement?.style.setProperty('--xy-minimap-mask-stroke-width-props', `${maskStrokeWidth * g.viewScale}`);
    }
  };

  get style() {
    const { args } = this;
    return styleString({
      '--xy-minimap-background-color-props': args.bgColor,
      '--xy-minimap-mask-background-color-props': args.maskColor,
      '--xy-minimap-mask-stroke-color-props': args.maskStrokeColor,
      '--xy-minimap-mask-stroke-width-props':
        typeof args.maskStrokeWidth === 'number' ? `${args.maskStrokeWidth * this.viewScale}` : undefined,
      '--xy-minimap-node-background-color-props': typeof args.nodeColor === 'string' ? args.nodeColor : undefined,
      '--xy-minimap-node-stroke-color-props': typeof args.nodeStrokeColor === 'string' ? args.nodeStrokeColor : undefined,
      '--xy-minimap-node-stroke-width-props': args.nodeStrokeWidth === undefined ? undefined : `${args.nodeStrokeWidth}`,
    });
  }

  get panelClass() {
    return classNames('ember-flow__minimap', { pannable: this.args.pannable, zoomable: this.args.zoomable });
  }

  nodeStyle = (mini: MiniNode) =>
    styleString({ fill: mini.fill, stroke: mini.strokeColor, strokeWidth: this.args.nodeStrokeWidth });

  setup = modifier((svg: SVGSVGElement, [panZoom]: [PanZoomInstance | null]) => {
    if (!panZoom) return;
    const instance = XYMinimap({
      domNode: svg,
      panZoom,
      getTransform: () => this.store.liveTransform,
      getViewScale: () => this.geometryFor(this.store.liveTransform).viewScale,
    });
    this.#instance = instance;
    return () => {
      instance.destroy();
      if (this.#instance === instance) this.#instance = null;
    };
  });

  sync = modifier(
    (
      _svg: SVGSVGElement,
      [, pannable, zoomable, inversePan, zoomStep]: [unknown, boolean?, boolean?, boolean?, number?],
    ) => {
      this.#instance?.update({
        translateExtent: this.store.translateExtent,
        width: this.store.width,
        height: this.store.height,
        inversePan: inversePan ?? false,
        pannable: pannable ?? false,
        zoomStep: zoomStep ?? 1,
        zoomable: zoomable ?? false,
      });
    },
  );

  onSvgClick = (event: MouseEvent) => {
    const [x, y] = this.#instance?.pointer(event) ?? [0, 0];
    this.args.onClick?.({ event, position: { x, y } });
  };

  #nodeEvent(name: string, argName: keyof MiniMapSignature['Args'], node: InternalNode, event: MouseEvent) {
    const params = { event, node: node.internals.userNode, connectedEdges: getConnectedEdges([node], this.store.edges) };
    this.store.emit(name, params);
    (this.args[argName] as ((p: MiniMapNodeEvent) => void) | undefined)?.(params);
  }

  onNodeClick = (node: InternalNode, event: MouseEvent) => this.#nodeEvent('onMiniMapNodeClick', 'onNodeClick', node, event);
  onNodeDblClick = (node: InternalNode, event: MouseEvent) =>
    this.#nodeEvent('onMiniMapNodeDoubleClick', 'onNodeDoubleClick', node, event);
  onNodeEnter = (node: InternalNode, event: MouseEvent) =>
    this.#nodeEvent('onMiniMapNodeMouseEnter', 'onNodeMouseEnter', node, event);
  onNodeMove = (node: InternalNode, event: MouseEvent) =>
    this.#nodeEvent('onMiniMapNodeMouseMove', 'onNodeMouseMove', node, event);
  onNodeLeave = (node: InternalNode, event: MouseEvent) =>
    this.#nodeEvent('onMiniMapNodeMouseLeave', 'onNodeMouseLeave', node, event);

  <template>
    <Panel class={{this.panelClass}} style={{this.style}} @position={{if @position @position "bottom-right"}} ...attributes>
      <svg
        width={{this.elementWidth}}
        height={{this.elementHeight}}
        viewBox={{this.viewBoxAttr}}
        aria-labelledby={{this.titleId}}
        role="img"
        class="ember-flow__minimap-svg"
        {{this.setup this.store.panZoom}}
        {{liveTransform this.store this.applyTransform}}
        {{this.sync this.store.panZoom @pannable @zoomable @inversePan @zoomStep}}
        {{on "click" this.onSvgClick}}
      >
        {{#if this.label}}
          <title id={{this.titleId}}>{{this.label}}</title>
        {{/if}}
        {{#each this.nodes key="node.id" as |mini|}}
          {{#if @nodeComponent}}
            <@nodeComponent
              @id={{mini.node.id}}
              @x={{mini.x}}
              @y={{mini.y}}
              @width={{mini.width}}
              @height={{mini.height}}
              @borderRadius={{this.borderRadius}}
              @className={{mini.className}}
              @color={{mini.color}}
              @shapeRendering={{this.shapeRendering}}
              @strokeColor={{mini.strokeColor}}
              @strokeWidth={{@nodeStrokeWidth}}
              @selected={{if mini.node.selected true false}}
            />
          {{else}}
            <rect
              id={{mini.node.id}}
              class={{mini.className}}
              x={{mini.x}}
              y={{mini.y}}
              rx={{this.borderRadius}}
              ry={{this.borderRadius}}
              width={{mini.width}}
              height={{mini.height}}
              style={{this.nodeStyle mini}}
              shape-rendering={{this.shapeRendering}}
              {{on "click" (fn this.onNodeClick mini.node)}}
              {{on "dblclick" (fn this.onNodeDblClick mini.node)}}
              {{on "mouseenter" (fn this.onNodeEnter mini.node)}}
              {{on "mousemove" (fn this.onNodeMove mini.node)}}
              {{on "mouseleave" (fn this.onNodeLeave mini.node)}}
            />
          {{/if}}
        {{/each}}
        <path d={{this.maskPath}} class="ember-flow__minimap-mask" fill-rule="evenodd" pointer-events="none" />
      </svg>
    </Panel>
  </template>
}
