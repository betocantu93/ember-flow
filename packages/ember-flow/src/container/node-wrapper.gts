import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { getNodeDimensions, getNodesInside, isInputDOMNode, nodeHasDimensions } from '@xyflow/system';
import { NODE_ID, provide } from '../context.ts';
import Drag, { type DragEventArgs } from '../modifiers/drag.ts';
import ObserveNode from '../modifiers/observe-node.ts';
import { ARIA_NODE_DESC_KEY, arrowKeyDiffs, elementSelectionKeys } from '../utils/a11y.ts';
import { builtinNodeTypes } from '../nodes/index.ts';
import type { FlowStore } from '../store/flow-store.ts';
import type { InternalNode, NodeComponent } from '../types.ts';
import { classNames, styleString } from '../utils/style.ts';

interface Signature {
  Args: { id: string; store: FlowStore; resizeObserver: ResizeObserver | null };
}

const isInitialized = (node: InternalNode): boolean =>
  Boolean(node.measured.width && node.measured.height && node.internals.handleBounds);

/** Port of @xyflow/vue's NodeWrapper: positions, sizes and measures one node; renders its type component. */
export default class NodeWrapper extends Component<Signature> {
  @provide(NODE_ID)
  get nodeId() {
    return this.args.id;
  }

  @tracked dragging = false;

  /** Per-key tag: a change to another node does not re-render this one. */
  get node(): InternalNode | undefined {
    return this.args.store.nodeLookup.get(this.args.id);
  }

  get isDraggable() {
    return this.node?.draggable ?? this.args.store.nodesDraggable;
  }

  get isSelectable() {
    return this.node?.selectable ?? this.args.store.elementsSelectable;
  }

  get isConnectable() {
    return this.node?.connectable ?? this.args.store.nodesConnectable;
  }

  get isFocusable() {
    return this.node?.focusable ?? this.args.store.nodesFocusable;
  }

  @cached
  get typeInfo(): { name: string; component: NodeComponent } {
    const name = this.node?.type || 'default';
    const registered = this.args.store.nodeTypes[name] ?? builtinNodeTypes[name];
    if (registered) return { name, component: registered };
    return { name: 'default', component: builtinNodeTypes['default']! };
  }

  get className() {
    const node = this.node!;
    const { store } = this.args;
    return classNames(
      'ember-flow__node',
      `ember-flow__node-${this.typeInfo.name}`,
      this.isDraggable && store.noPanClassName,
      {
        dragging: this.dragging,
        draggable: this.isDraggable,
        selected: node.selected,
        selectable: this.isSelectable,
        parent: node.internals.isParent,
      },
      node.class ?? undefined,
    );
  }

  get style() {
    const node = this.node!;
    const userStyle = { ...node.style };
    const isMeasured = !!node.internals.handleBounds;
    const width = node.width ?? (isMeasured ? undefined : node.initialWidth);
    const height = node.height ?? (isMeasured ? undefined : node.initialHeight);
    if (userStyle.width == null && width != null) userStyle.width = width;
    if (userStyle.height == null && height != null) userStyle.height = height;
    const zIndex = node.internals.z ?? Number(userStyle.zIndex ?? 0);
    const { x, y } = node.internals.positionAbsolute;
    const hasPointerEvents = this.isSelectable || this.isDraggable;
    return styleString(
      {
        visibility: nodeHasDimensions(node) ? 'visible' : 'hidden',
        zIndex,
        transform: `translate(${x}px,${y}px)`,
        pointerEvents: hasPointerEvents ? 'all' : 'none',
      },
      userStyle,
    );
  }

  get dimensions() {
    return getNodeDimensions(this.node!);
  }

  get ariaDescribedBy() {
    return this.args.store.disableKeyboardA11y ? undefined : `${ARIA_NODE_DESC_KEY}-${this.args.store.id}`;
  }

  // ---- drag ------------------------------------------------------------------------------------

  setDragging = (dragging: boolean) => {
    this.dragging = dragging;
  };

  onDragStart = (args: DragEventArgs) => this.args.store.emit('onNodeDragStart', args);
  onDrag = (args: DragEventArgs) => this.args.store.emit('onNodeDrag', args);
  onDragStop = (args: DragEventArgs) => this.args.store.emit('onNodeDragStop', args);

  // ---- pointer events (port of @xyflow/vue NodeWrapper) -----------------------------------------

  #userNode() {
    return this.args.store.systemNodeLookup.get(this.args.id)?.internals.userNode;
  }

  onMouseEnter = (event: MouseEvent) => {
    const node = this.#userNode();
    if (node && !this.dragging) this.args.store.emit('onNodeMouseEnter', { event, node });
  };

  onMouseMove = (event: MouseEvent) => {
    const node = this.#userNode();
    if (node && !this.dragging) this.args.store.emit('onNodeMouseMove', { event, node });
  };

  onMouseLeave = (event: MouseEvent) => {
    const node = this.#userNode();
    if (node && !this.dragging) this.args.store.emit('onNodeMouseLeave', { event, node });
  };

  onContextMenu = (event: MouseEvent) => {
    const node = this.#userNode();
    if (node) this.args.store.emit('onNodeContextMenu', { event, node });
  };

  onDoubleClick = (event: MouseEvent) => {
    const node = this.#userNode();
    if (node) this.args.store.emit('onNodeDoubleClick', { event, node });
  };

  onClick = (event: MouseEvent) => {
    const { store } = this.args;
    const node = this.#userNode();
    if (!node) return;
    // with selectNodesOnDrag (and a draggable node) XYDrag already selected it on pointerdown
    if (this.isSelectable && (!store.selectNodesOnDrag || !this.isDraggable || store.nodeDragThreshold > 0)) {
      store.handleNodeClick(this.args.id, false, event.currentTarget as HTMLElement);
    }
    store.emit('onNodeClick', { event, node });
  };

  onKeyDown = (event: KeyboardEvent) => {
    const { store } = this.args;
    const node = store.systemNodeLookup.get(this.args.id);
    if (!node || isInputDOMNode(event) || store.disableKeyboardA11y) return;

    if (elementSelectionKeys.includes(event.key) && this.isSelectable) {
      store.handleNodeClick(this.args.id, event.key === 'Escape', event.currentTarget as HTMLElement);
    } else if (this.isDraggable && node.selected && arrowKeyDiffs[event.key]) {
      // prevent page scrolling
      event.preventDefault();
      const updates = store.moveSelectedNodes(arrowKeyDiffs[event.key]!, event.shiftKey);
      // announce the position after the move, including snapping and extent clamping
      const positionAbsolute = updates.get(node.id)?.internals.positionAbsolute;
      if (!positionAbsolute) return;
      store.ariaLiveMessage = store.ariaLabelConfig['node.a11yDescription.ariaLiveMessage']({
        direction: event.key.replace('Arrow', '').toLowerCase(),
        x: ~~positionAbsolute.x,
        y: ~~positionAbsolute.y,
      });
    }
  };

  onFocus = (event: FocusEvent) => {
    const { store } = this.args;
    const node = store.systemNodeLookup.get(this.args.id);
    const element = event.currentTarget as HTMLElement;
    if (!node || store.disableKeyboardA11y || !store.autoPanOnNodeFocus || !element.matches(':focus-visible')) {
      return;
    }
    const withinViewport =
      getNodesInside(
        new Map([[node.id, node]]),
        { x: 0, y: 0, width: store.width, height: store.height },
        store.transform,
        true,
      ).length > 0;
    if (!withinViewport) {
      void store.setCenter(
        node.internals.positionAbsolute.x + (node.measured.width ?? 0) / 2,
        node.internals.positionAbsolute.y + (node.measured.height ?? 0) / 2,
        { zoom: store.transform[2] },
      );
    }
  };

  <template>
    {{#let this.node as |node|}}
      {{#if node}}
        {{#unless node.hidden}}
          <div
            data-id={{node.id}}
            class={{this.className}}
            style={{this.style}}
            tabindex={{if this.isFocusable "0"}}
            role={{if this.isFocusable (if node.ariaRole node.ariaRole "group")}}
            aria-describedby={{this.ariaDescribedBy}}
            aria-label={{node.ariaLabel}}
            aria-roledescription="node"
            {{on "mouseenter" this.onMouseEnter}}
            {{on "mousemove" this.onMouseMove}}
            {{on "mouseleave" this.onMouseLeave}}
            {{on "contextmenu" this.onContextMenu}}
            {{on "click" this.onClick}}
            {{on "dblclick" this.onDoubleClick}}
            {{on "keydown" this.onKeyDown}}
            {{on "focus" this.onFocus}}
            {{Drag
              @store
              nodeId=node.id
              disabled=(if this.isDraggable false true)
              selectable=this.isSelectable
              dragHandle=node.dragHandle
              onDragStart=this.onDragStart
              onDrag=this.onDrag
              onDragStop=this.onDragStop
              onDraggingChange=this.setDragging
            }}
            {{ObserveNode
              @store
              @resizeObserver
              node.id
              type=node.type
              sourcePosition=node.sourcePosition
              targetPosition=node.targetPosition
              initialized=(isInitialized node)
            }}
          >
            <this.typeInfo.component
              @id={{node.id}}
              @type={{node.type}}
              @data={{node.data}}
              @selected={{if node.selected true false}}
              @dragging={{this.dragging}}
              @draggable={{this.isDraggable}}
              @selectable={{this.isSelectable}}
              @deletable={{if node.deletable node.deletable true}}
              @isConnectable={{this.isConnectable}}
              @zIndex={{node.internals.z}}
              @positionAbsoluteX={{node.internals.positionAbsolute.x}}
              @positionAbsoluteY={{node.internals.positionAbsolute.y}}
              @width={{this.dimensions.width}}
              @height={{this.dimensions.height}}
              @parentId={{node.parentId}}
              @sourcePosition={{node.sourcePosition}}
              @targetPosition={{node.targetPosition}}
              @dragHandle={{node.dragHandle}}
            />
          </div>
        {{/unless}}
      {{/if}}
    {{/let}}
  </template>
}
