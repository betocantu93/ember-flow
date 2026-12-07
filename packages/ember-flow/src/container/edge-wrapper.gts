import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import {
  errorMessages,
  isNumeric,
  getEdgePosition,
  getElevatedEdgeZIndex,
  getMarkerId,
  Position,
  type Connection,
  type FinalConnectionState,
  type HandleType,
} from '@xyflow/system';
import { on } from '@ember/modifier';
import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type { Listeners } from '../modifiers/listen.ts';
import { builtinPaths, type PathResult } from '../edges/path-edges.gts';
import EdgeText from '../edges/edge-text.gts';
import { applyAttrs, type Attrs } from '../utils/attrs.ts';
import { elementSelectionKeys } from '../utils/a11y.ts';
import { EDGE_ID, provide } from '../context.ts';
import { builtinEdgeTypes } from '../edges/index.ts';
import type { FlowStore } from '../store/flow-store.ts';
import type { Edge, EdgeComponent } from '../types.ts';
import { classNames, styleString } from '../utils/style.ts';

interface Signature {
  Args: { id: string; store: FlowStore };
}

/** Port of @xyflow/vue's EdgeWrapper: one `<svg>` per edge, positioned from its nodes' handle bounds. */
export default class EdgeWrapper extends Component<Signature> {
  @provide(EDGE_ID)
  get edgeId() {
    return this.args.id;
  }

  get edge(): Edge | undefined {
    const stored = this.args.store.edgeLookup.get(this.args.id);
    if (!stored) return undefined;
    const defaults = this.args.store.defaultEdgeOptions;
    return defaults ? ({ ...defaults, ...stored } as Edge) : stored;
  }

  @cached
  get typeInfo(): { name: string; component: EdgeComponent } {
    const name = this.edge?.type || 'default';
    const registered = this.args.store.edgeTypes[name] ?? builtinEdgeTypes[name];
    if (registered) return { name, component: registered };
    this.args.store.reportError('011', errorMessages['error011'](name));
    return { name: 'default', component: builtinEdgeTypes['default']! };
  }

  get isSelectable() {
    return this.edge?.selectable ?? this.args.store.elementsSelectable;
  }

  get isReconnectable() {
    return this.edge?.reconnectable ?? this.args.store.edgesReconnectable;
  }

  /** While a reconnect drag runs, the edge itself is not drawn (the connection line is). */
  /** Every listener of the edge group, added by one modifier (see `listen`). */
  listeners: Listeners = {
    click: (event) => this.onClick(event),
    contextmenu: (event) => this.onContextMenu(event),
    dblclick: (event) => this.onDoubleClick(event),
    mouseenter: (event) => this.onMouseEnter(event),
    mousemove: (event) => this.onMouseMove(event),
    mouseleave: (event) => this.onMouseLeave(event),
    keydown: (event) => this.onKeyDown(event),
  };

  @tracked updating = false;
  /** Pointer over a reconnect anchor. */
  @tracked mouseOver = false;
  #reconnectHandleType: HandleType = 'source';

  @cached
  get hasReconnectListener() {
    const { callbacks } = this.args.store;
    return Boolean(callbacks['onReconnect'] || callbacks['onReconnectStart'] || callbacks['onReconnectEnd']);
  }

  /** Which ends get a reconnect anchor. */
  @cached
  get anchors(): { source: boolean; target: boolean } {
    const reconnectable = this.hasReconnectListener && this.isReconnectable;
    return {
      source: reconnectable === true || reconnectable === 'source',
      target: reconnectable === true || reconnectable === 'target',
    };
  }

  anchorX = (x: number, position: Position) => {
    const r = this.args.store.reconnectRadius;
    return position === Position.Left ? x - r : position === Position.Right ? x + r : x;
  };

  anchorY = (y: number, position: Position) => {
    const r = this.args.store.reconnectRadius;
    return position === Position.Top ? y - r : position === Position.Bottom ? y + r : y;
  };

  onAnchorEnter = () => (this.mouseOver = true);
  onAnchorOut = () => (this.mouseOver = false);
  onSourceAnchorDown = (event: MouseEvent) => this.#reconnect(event, true);
  onTargetAnchorDown = (event: MouseEvent) => this.#reconnect(event, false);

  #reconnect(event: MouseEvent, isSourceHandle: boolean) {
    const edge = this.edge;
    if (event.button !== 0 || !edge) return;
    const { store } = this.args;
    const handleType: HandleType = isSourceHandle ? 'target' : 'source';
    this.#reconnectHandleType = handleType;
    store.startConnection(event, {
      nodeId: isSourceHandle ? edge.target : edge.source,
      handleId: (isSourceHandle ? edge.targetHandle : edge.sourceHandle) ?? null,
      type: handleType,
      reconnectHandleType: handleType,
      onReconnectStart: (evt) => {
        this.updating = true;
        const stored = this.#stored();
        if (stored) store.emit('onReconnectStart', { event: evt, edge: stored, handleType: this.#reconnectHandleType });
      },
      onReconnect: (evt, connection: Connection) => {
        const stored = this.#stored();
        if (stored) store.emit('onReconnect', { event: evt, edge: stored, connection });
      },
      onReconnectEnd: (evt, connectionState: FinalConnectionState) => {
        const stored = this.#stored();
        if (stored) {
          store.emit('onReconnectEnd', { event: evt, edge: stored, handleType: this.#reconnectHandleType, connectionState });
        }
        this.updating = false;
      },
    });
  }

  /** Untracked: set by the CaptureElement modifier, only read in event handlers. */
  element: SVGGElement | null = null;
  setElement = (el: SVGGElement | null) => (this.element = el);

  #stored(): Edge | undefined {
    return this.args.store.edgeLookup.get(this.args.id);
  }

  onClick = (event: MouseEvent) => {
    const { store } = this.args;
    const edge = this.#stored();
    if (!edge) return;
    if (this.isSelectable) {
      store.nodesSelectionActive = false;
      if (edge.selected && store.multiSelectionActive) {
        store.removeSelectedEdges([edge]);
        this.element?.blur();
      } else {
        store.addSelectedEdges([edge]);
      }
    }
    store.emit('onEdgeClick', { event, edge });
  };

  #emitMouse = (name: string) => (event: MouseEvent) => {
    const edge = this.#stored();
    if (edge) this.args.store.emit(name, { event, edge });
  };

  onContextMenu = this.#emitMouse('onEdgeContextMenu');
  onDoubleClick = this.#emitMouse('onEdgeDoubleClick');
  onMouseEnter = this.#emitMouse('onEdgeMouseEnter');
  onMouseMove = this.#emitMouse('onEdgeMouseMove');
  onMouseLeave = this.#emitMouse('onEdgeMouseLeave');

  onKeyDown = (event: KeyboardEvent) => {
    const { store } = this.args;
    const edge = this.#stored();
    if (!edge || !this.isFocusable || store.disableKeyboardA11y) return;
    if (!elementSelectionKeys.includes(event.key) || !this.isSelectable) return;
    if (event.key === 'Escape') {
      this.element?.blur();
      store.removeSelectedEdges([edge]);
    } else {
      store.addSelectedEdges([edge]);
    }
  };

  get isFocusable() {
    return this.edge?.focusable ?? this.args.store.edgesFocusable;
  }

  /** Everything needed to render, or null when the edge cannot be drawn (yet). */
  @cached
  get layout() {
    const edge = this.edge;
    if (!edge || edge.hidden) return null;
    const { store } = this.args;
    const sourceNode = store.nodeLookup.get(edge.source);
    const targetNode = store.nodeLookup.get(edge.target);
    if (!sourceNode || !targetNode || sourceNode.hidden || targetNode.hidden) return null;

    const position = getEdgePosition({
      id: edge.id,
      sourceNode,
      targetNode,
      sourceHandle: edge.sourceHandle || null,
      targetHandle: edge.targetHandle || null,
      connectionMode: store.connectionMode,
      onError: (code, message) => store.reportError(code, message),
    });
    if (!position) return null;

    const zIndex = getElevatedEdgeZIndex({
      sourceNode,
      targetNode,
      selected: edge.selected ?? false,
      zIndex: typeof edge.zIndex === 'number' ? edge.zIndex : 0,
      elevateOnSelect: store.elevateEdgesOnSelect,
      zIndexMode: store.zIndexMode,
    });

    return { edge, position, zIndex };
  }

  marker = (marker: Edge['markerEnd']) =>
    marker ? `url('#${getMarkerId(marker, this.args.store.id)}')` : undefined;

  /**
   * The path function when the edge's type is a built-in one (bezier, straight, step, ...): the
   * wrapper then draws the paths itself, from its element modifier, instead of rendering
   * BezierEdge > BaseEdge with thirty arguments. Same DOM; a fraction of the tags (see EdgeElement).
   */
  get builtinPath(): ((input: Parameters<NonNullable<ReturnType<typeof builtinPaths.get>>>[0]) => PathResult) | undefined {
    return builtinPaths.get(this.typeInfo.component);
  }

  /** The built-in path, its label position, and the label to show (if any). */
  @cached
  get drawn(): { path: string; labelX: number; labelY: number } | null {
    const layout = this.layout;
    const pathFor = this.builtinPath;
    if (!layout || !pathFor) return null;
    const [path, labelX, labelY] = pathFor({ ...layout.position, pathOptions: layout.edge.pathOptions });
    return { path, labelX, labelY };
  }

  get interactionWidth() {
    const width = this.edge?.interactionWidth;
    return width === undefined ? 20 : width;
  }

  /** Label of a built-in edge, when it has one and a position. */
  get label() {
    const edge = this.edge;
    const drawn = this.drawn;
    if (!edge?.label || !drawn || !isNumeric(drawn.labelX) || !isNumeric(drawn.labelY)) return null;
    return { edge, x: drawn.labelX, y: drawn.labelY };
  }

  /** Attributes of the `<svg>`, the `<g>` and (built-in types) the two paths, set by EdgeElement. */
  get elementAttrs(): { svg: Attrs; group: Attrs; path: Attrs | null; interaction: Attrs | null } | null {
    const layout = this.layout;
    if (!layout) return null;
    const { edge, zIndex } = layout;
    const { store } = this.args;
    const isSelectable = this.isSelectable;
    const isFocusable = this.isFocusable;
    const ariaLabel =
      (edge.ariaLabel as string | null | undefined) === null
        ? null
        : (edge.ariaLabel ?? `Edge from ${edge.source} to ${edge.target}`);
    const drawn = this.drawn;
    return {
      svg: { style: styleString({ zIndex }).toString() },
      group: {
        'data-id': edge.id,
        class: classNames(
          'ember-flow__edge',
          `ember-flow__edge-${this.typeInfo.name}`,
          store.noPanClassName,
          edge.class ?? undefined,
          {
            updating: this.mouseOver,
            selected: edge.selected,
            animated: edge.animated,
            inactive: !isSelectable && !store.callbacks['onEdgeClick'],
            selectable: isSelectable,
          },
        ),
        tabindex: isFocusable ? '0' : null,
        role: isFocusable ? 'group' : 'img',
        'aria-label': ariaLabel,
        'aria-describedby': isFocusable ? `ember-flow__edge-desc-${store.id}` : null,
      },
      path: drawn
        ? {
            id: edge.id,
            d: drawn.path,
            style: edge.style ? styleString(edge.style).toString() : null,
            'marker-end': this.marker(edge.markerEnd) ?? null,
            'marker-start': this.marker(edge.markerStart) ?? null,
          }
        : null,
      interaction: drawn && this.interactionWidth ? { d: drawn.path, 'stroke-width': String(this.interactionWidth) } : null,
    };
  }

  <template>
    {{#if this.layout}}
      <svg>
        <g aria-roledescription="edge" {{EdgeElement this}}>
          {{#unless this.updating}}
            {{#if this.drawn}}
              <path class="ember-flow__edge-path" />
              {{#if this.interactionWidth}}
                <path fill="none" stroke-opacity="0" class="ember-flow__edge-interaction" />
              {{/if}}
              {{#let this.label as |label|}}
                {{#if label}}
                  <EdgeText
                    @x={{label.x}}
                    @y={{label.y}}
                    @label={{label.edge.label}}
                    @labelStyle={{label.edge.labelStyle}}
                    @labelShowBg={{label.edge.labelShowBg}}
                    @labelBgStyle={{label.edge.labelBgStyle}}
                    @labelBgPadding={{label.edge.labelBgPadding}}
                    @labelBgBorderRadius={{label.edge.labelBgBorderRadius}}
                  />
                {{/if}}
              {{/let}}
            {{else}}
              {{#let this.layout as |layout|}}
                <this.typeInfo.component
                  @id={{layout.edge.id}}
                  @source={{layout.edge.source}}
                  @target={{layout.edge.target}}
                  @type={{layout.edge.type}}
                  @data={{layout.edge.data}}
                  @selected={{layout.edge.selected}}
                  @animated={{layout.edge.animated}}
                  @selectable={{this.isSelectable}}
                  @reconnectable={{this.isReconnectable}}
                  @deletable={{layout.edge.deletable}}
                  @label={{layout.edge.label}}
                  @labelStyle={{layout.edge.labelStyle}}
                  @labelShowBg={{layout.edge.labelShowBg}}
                  @labelBgStyle={{layout.edge.labelBgStyle}}
                  @labelBgPadding={{layout.edge.labelBgPadding}}
                  @labelBgBorderRadius={{layout.edge.labelBgBorderRadius}}
                  @style={{layout.edge.style}}
                  @markerStart={{this.marker layout.edge.markerStart}}
                  @markerEnd={{this.marker layout.edge.markerEnd}}
                  @sourceX={{layout.position.sourceX}}
                  @sourceY={{layout.position.sourceY}}
                  @targetX={{layout.position.targetX}}
                  @targetY={{layout.position.targetY}}
                  @sourcePosition={{layout.position.sourcePosition}}
                  @targetPosition={{layout.position.targetPosition}}
                  @sourceHandleId={{layout.edge.sourceHandle}}
                  @targetHandleId={{layout.edge.targetHandle}}
                  @interactionWidth={{layout.edge.interactionWidth}}
                  @pathOptions={{layout.edge.pathOptions}}
                />
              {{/let}}
            {{/if}}
          {{/unless}}
          {{#if this.anchors.source}}
            {{#let this.layout as |layout|}}
              <g
                {{on "mousedown" this.onSourceAnchorDown}}
                {{on "mouseenter" this.onAnchorEnter}}
                {{on "mouseout" this.onAnchorOut}}
              >
                <circle
                  class="ember-flow__edgeupdater ember-flow__edgeupdater-source"
                  data-type="source"
                  cx={{this.anchorX layout.position.sourceX layout.position.sourcePosition}}
                  cy={{this.anchorY layout.position.sourceY layout.position.sourcePosition}}
                  r={{@store.reconnectRadius}}
                  stroke="transparent"
                  fill="transparent"
                />
              </g>
            {{/let}}
          {{/if}}
          {{#if this.anchors.target}}
            {{#let this.layout as |layout|}}
              <g
                {{on "mousedown" this.onTargetAnchorDown}}
                {{on "mouseenter" this.onAnchorEnter}}
                {{on "mouseout" this.onAnchorOut}}
              >
                <circle
                  class="ember-flow__edgeupdater ember-flow__edgeupdater-target"
                  data-type="target"
                  cx={{this.anchorX layout.position.targetX layout.position.targetPosition}}
                  cy={{this.anchorY layout.position.targetY layout.position.targetPosition}}
                  r={{@store.reconnectRadius}}
                  stroke="transparent"
                  fill="transparent"
                />
              </g>
            {{/let}}
          {{/if}}
        </g>
      </svg>
    {{/if}}
  </template>
}

/**
 * Everything dynamic about an edge in one modifier on its `<g>`: the `<svg>`'s z-index, the group's
 * attributes and listeners, and for built-in types the visible and interaction paths. One tag per
 * edge instead of one per binding (see modifiers/node-element.ts for why that matters).
 */
class EdgeElement extends Modifier<{ Element: SVGGElement; Args: { Positional: [wrapper: EdgeWrapper] } }> {
  #svg: Attrs | null = null;
  #group: Attrs | null = null;
  #path: Attrs | null = null;
  #interaction: Attrs | null = null;
  #pathElement: Element | null = null;
  #interactionElement: Element | null = null;
  #cleanup: (() => void) | null = null;

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => this.#cleanup?.());
  }

  modify(element: SVGGElement, [wrapper]: [EdgeWrapper]) {
    if (!this.#cleanup) {
      wrapper.setElement(element);
      const entries = Object.entries(wrapper.listeners) as [string, EventListener][];
      for (const [name, handler] of entries) element.addEventListener(name, handler);
      this.#cleanup = () => {
        for (const [name, handler] of entries) element.removeEventListener(name, handler);
        wrapper.setElement(null);
      };
    }
    const attrs = wrapper.elementAttrs;
    if (!attrs) return;
    if (element.parentElement) this.#svg = applyAttrs(element.parentElement, this.#svg, attrs.svg);
    this.#group = applyAttrs(element, this.#group, attrs.group);

    // the paths are re-created when the edge stops `updating` or its interaction width toggles:
    // start from scratch with new elements
    void wrapper.updating;
    const path = element.querySelector(':scope > path.ember-flow__edge-path');
    const interaction = element.querySelector(':scope > path.ember-flow__edge-interaction');
    if (path !== this.#pathElement) [this.#pathElement, this.#path] = [path, null];
    if (interaction !== this.#interactionElement) [this.#interactionElement, this.#interaction] = [interaction, null];
    if (path && attrs.path) this.#path = applyAttrs(path, this.#path, attrs.path);
    if (interaction && attrs.interaction) this.#interaction = applyAttrs(interaction, this.#interaction, attrs.interaction);
  }
}
