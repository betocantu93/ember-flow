import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import {
  errorMessages,
  getEdgePosition,
  getElevatedEdgeZIndex,
  getMarkerId,
  Position,
  type Connection,
  type FinalConnectionState,
  type HandleType,
} from '@xyflow/system';
import { concat } from '@ember/helper';
import { on } from '@ember/modifier';
import CaptureElement from '../modifiers/capture-element.ts';
import listen, { type Listeners } from '../modifiers/listen.ts';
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

  @cached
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

  @cached
  get isSelectable() {
    return this.edge?.selectable ?? this.args.store.elementsSelectable;
  }

  @cached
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

  @cached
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

  svgStyle = (zIndex: number) => styleString({ zIndex });

  className = (edge: Edge) =>
    classNames(
      'ember-flow__edge',
      `ember-flow__edge-${this.typeInfo.name}`,
      this.args.store.noPanClassName,
      edge.class ?? undefined,
      {
        updating: this.mouseOver,
        selected: edge.selected,
        animated: edge.animated,
        inactive: !this.isSelectable && !this.args.store.callbacks['onEdgeClick'],
        selectable: this.isSelectable,
      },
    );

  ariaLabel = (edge: Edge) =>
    (edge.ariaLabel as string | null | undefined) === null
      ? undefined
      : (edge.ariaLabel ?? `Edge from ${edge.source} to ${edge.target}`);

  <template>
    {{#let this.layout as |layout|}}
      {{#if layout}}
        <svg style={{this.svgStyle layout.zIndex}}>
          <g
            data-id={{layout.edge.id}}
            class={{this.className layout.edge}}
            tabindex={{if this.isFocusable "0"}}
            role={{if this.isFocusable "group" "img"}}
            aria-label={{this.ariaLabel layout.edge}}
            aria-describedby={{if this.isFocusable (concat "ember-flow__edge-desc-" @store.id)}}
            aria-roledescription="edge"
            {{CaptureElement this.setElement}}
            {{listen this.listeners}}
          >
            {{#unless this.updating}}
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
            {{/unless}}
            {{#if this.anchors.source}}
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
            {{/if}}
            {{#if this.anchors.target}}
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
            {{/if}}
          </g>
        </svg>
      {{/if}}
    {{/let}}
  </template>
}
