import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { getEdgePosition, getElevatedEdgeZIndex, getMarkerId } from '@xyflow/system';
import { concat } from '@ember/helper';
import { on } from '@ember/modifier';
import CaptureElement from '../modifiers/capture-element.ts';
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
    return { name: 'default', component: builtinEdgeTypes['default']! };
  }

  get isSelectable() {
    return this.edge?.selectable ?? this.args.store.elementsSelectable;
  }

  get isReconnectable() {
    return this.edge?.reconnectable ?? this.args.store.edgesReconnectable;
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
            {{on "click" this.onClick}}
            {{on "contextmenu" this.onContextMenu}}
            {{on "dblclick" this.onDoubleClick}}
            {{on "mouseenter" this.onMouseEnter}}
            {{on "mousemove" this.onMouseMove}}
            {{on "mouseleave" this.onMouseLeave}}
            {{on "keydown" this.onKeyDown}}
          >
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
          </g>
        </svg>
      {{/if}}
    {{/let}}
  </template>
}
