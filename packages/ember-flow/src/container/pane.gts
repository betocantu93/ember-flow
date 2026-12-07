import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { registerDestructor } from '@ember/destroyable';
import {
  areSetsEqual,
  calcAutoPan,
  EdgeChangeset,
  getEventPosition,
  getNodesInside,
  getSelectionChanges,
  isLeftClickPan,
  NodeChangeset,
  pointToRendererPoint,
  rendererPointToPoint,
  SelectionMode,
  type FinalConnectionState,
  type XYPosition,
} from '@xyflow/system';
import NodesSelection from '../components/nodes-selection.gts';
import UserSelection from '../components/user-selection.gts';
import CaptureElement from '../modifiers/capture-element.ts';
import type { FlowStore } from '../store/flow-store.ts';
import { classNames } from '../utils/style.ts';

interface Signature {
  Args: { store: FlowStore };
  Blocks: { default: [] };
}

/**
 * Port of @xyflow/vue's Pane: pane clicks, the selection marquee (with auto-pan), and the
 * rectangle around a multi-node selection.
 */
export default class Pane extends Component<Signature> {
  container: HTMLDivElement | null = null;
  setContainer = (element: HTMLDivElement) => {
    this.container = element;
  };

  #selectedNodeIds = new Set<string>();
  #selectedEdgeIds = new Set<string>();
  #containerBounds: DOMRect | null = null;
  /** Prevents the click that ends a selection drag. */
  #selectionInProgress = false;
  /** Prevents the click that follows dropping a dragged connection on the pane. */
  #connectionEndedOnPane = false;
  #selectionStarted = false;
  #autoPanId = 0;
  #autoPanStarted = false;
  #lastPointerPosition: XYPosition = { x: 0, y: 0 };

  constructor(owner: unknown, args: Signature['Args']) {
    super(owner as never, args);
    registerDestructor(this, () => this.#cleanupAutoPan());
  }

  get selectionKeyPressed() {
    return this.args.store.keys.selection.pressed;
  }

  get panOnDrag() {
    const { store } = this.args;
    return !this.selectionKeyPressed && (store.keys.pan.pressed || store.panOnDrag);
  }

  get isSelecting() {
    const { store } = this.args;
    return this.selectionKeyPressed || (store.selectionOnDrag === true && !isLeftClickPan(this.panOnDrag));
  }

  get hasActiveSelection() {
    const { store } = this.args;
    return store.elementsSelectable && (this.isSelecting || store.userSelectionActive);
  }

  get className() {
    const { store } = this.args;
    return classNames('ember-flow__pane', 'ember-flow__container', {
      draggable: this.panOnDrag === true || (Array.isArray(this.panOnDrag) && this.panOnDrag.includes(0)),
      dragging: store.paneDragging,
      selection: this.isSelecting,
      connecting: store.connection.inProgress,
    });
  }

  get showNodesSelection() {
    const { store } = this.args;
    return store.nodesSelectionActive && store.getSelectedNodes().length > 0;
  }

  // ---- clicks ---------------------------------------------------------------------------------

  onClick = (event: MouseEvent) => {
    if (this.hasActiveSelection || event.target !== this.container) return;
    this.#paneClick(event);
  };

  #paneClick(event: MouseEvent) {
    const { store } = this.args;
    if (this.#selectionInProgress || store.connection.inProgress || this.#connectionEndedOnPane) {
      this.#selectionInProgress = false;
      this.#connectionEndedOnPane = false;
      return;
    }

    // a pane click cancels a pending click connection
    if (store.connectionClickStartHandle) {
      store.emit('onClickConnectEnd', { event, connectionState: this.#cancelledClickConnectionState(event) });
      store.connectionClickStartHandle = null;
    }

    store.emit('onPaneClick', event);
    store.resetSelectedElements();
    store.nodesSelectionActive = false;
  }

  #cancelledClickConnectionState(event: MouseEvent): FinalConnectionState {
    const { store } = this.args;
    const fromHandle = store.connectionClickStartHandle!;
    const fromNode = store.systemNodeLookup.get(fromHandle.nodeId);
    const pointer = getEventPosition(event);
    if (!fromNode) {
      return {
        isValid: null,
        from: null,
        fromHandle: null,
        fromPosition: null,
        fromNode: null,
        to: null,
        toHandle: null,
        toPosition: null,
        toNode: null,
        pointer: null,
      };
    }
    return {
      isValid: null,
      from: { x: fromHandle.x, y: fromHandle.y },
      fromHandle: { ...fromHandle, width: 0, height: 0 },
      fromPosition: fromHandle.position,
      fromNode,
      to: pointer,
      toHandle: null,
      toPosition: null,
      toNode: null,
      pointer,
    } as FinalConnectionState;
  }

  /** Swallows the click that follows a selection drag. */
  onClickCapture = (event: MouseEvent) => {
    if (!this.hasActiveSelection) return;
    if (this.#selectionInProgress) {
      event.stopPropagation();
      this.#selectionInProgress = false;
    }
  };

  onContextMenu = (event: MouseEvent) => {
    if (event.target !== this.container) return;
    const { store } = this.args;
    if (Array.isArray(store.panOnDrag) && store.panOnDrag.includes(2)) {
      event.preventDefault();
      return;
    }
    store.emit('onPaneContextMenu', event);
  };

  onWheel = (event: WheelEvent) => {
    if (event.target !== this.container) return;
    this.args.store.emit('onPaneScroll', event);
  };

  onPointerEnter = (event: PointerEvent) => {
    if (!this.hasActiveSelection) this.args.store.emit('onPaneMouseEnter', event);
  };

  onPointerLeave = (event: PointerEvent) => {
    this.args.store.emit('onPaneMouseLeave', event);
  };

  // ---- selection marquee ---------------------------------------------------------------------

  onPointerDownCapture = (event: PointerEvent) => {
    if (!this.hasActiveSelection) return;
    const { store } = this.args;
    if (event.pointerType === 'touch' && store.panOnDrag !== false && !this.selectionKeyPressed) return;

    this.#containerBounds = store.domNode?.getBoundingClientRect() ?? null;

    const eventTargetIsContainer = event.target === this.container;
    // a child opts out of being swallowed by this capture handler with `nokey`
    const isNoKeyEvent = !eventTargetIsContainer && !!(event.target as HTMLElement).closest?.('.nokey');
    // holding the selection key starts a box over a node or edge too; `selectionOnDrag` only on the pane
    const isSelectionActive = (store.selectionOnDrag && eventTargetIsContainer) || this.selectionKeyPressed;

    if (
      isNoKeyEvent ||
      !store.elementsSelectable ||
      !this.isSelecting ||
      !isSelectionActive ||
      event.button !== 0 ||
      !event.isPrimary ||
      !this.#containerBounds
    ) {
      return;
    }

    (event.target as Element)?.setPointerCapture?.(event.pointerId);

    const { x, y } = getEventPosition(event, this.#containerBounds);
    this.#selectionStarted = true;
    this.#selectionInProgress = false;
    this.#autoPanStarted = false;

    // origin in flow coordinates, so it stays anchored to the canvas while auto-panning
    const flowStart = pointToRendererPoint({ x, y }, store.liveTransform);
    store.userSelectionRect = { width: 0, height: 0, startX: flowStart.x, startY: flowStart.y, x, y };

    // the box started over a node or edge: keep that element from also starting a drag
    if (!eventTargetIsContainer) {
      event.stopPropagation();
      event.preventDefault();
    }
  };

  #commitUserSelectionRect(mouseX: number, mouseY: number) {
    const { store } = this.args;
    const rect = store.userSelectionRect;
    if (!rect) return;

    const { startX = 0, startY = 0 } = rect;
    const screenStart = rendererPointToPoint({ x: startX, y: startY }, store.liveTransform);
    const nextRect = {
      startX,
      startY,
      x: mouseX < screenStart.x ? mouseX : screenStart.x,
      y: mouseY < screenStart.y ? mouseY : screenStart.y,
      width: Math.abs(mouseX - screenStart.x),
      height: Math.abs(mouseY - screenStart.y),
    };

    const prevNodeIds = this.#selectedNodeIds;
    const prevEdgeIds = this.#selectedEdgeIds;
    this.#selectedNodeIds = new Set(
      getNodesInside(
        store.systemNodeLookup,
        nextRect,
        store.liveTransform,
        store.selectionMode === SelectionMode.Partial,
        true,
      ).map((node) => node.id),
    );

    this.#selectedEdgeIds = new Set();
    const edgesSelectable = store.defaultEdgeOptions?.selectable ?? store.elementsSelectable;
    // all edges connected to the selected nodes
    for (const nodeId of this.#selectedNodeIds) {
      const connections = store.connectionLookup.get(nodeId);
      if (!connections) continue;
      for (const { edgeId } of connections.values()) {
        const edge = store.systemEdgeLookup.get(edgeId);
        if (edge && (edge.selectable ?? edgesSelectable)) this.#selectedEdgeIds.add(edgeId);
      }
    }

    if (!areSetsEqual(prevNodeIds, this.#selectedNodeIds)) {
      const changes = new NodeChangeset();
      changes.add(getSelectionChanges(store.systemNodeLookup, this.#selectedNodeIds));
      store.triggerNodesChange(changes);
    }
    if (!areSetsEqual(prevEdgeIds, this.#selectedEdgeIds)) {
      const changes = new EdgeChangeset();
      changes.add(getSelectionChanges(store.systemEdgeLookup, this.#selectedEdgeIds));
      store.triggerEdgesChange(changes);
    }

    store.userSelectionRect = nextRect;
    store.userSelectionActive = true;
    store.nodesSelectionActive = false;
  }

  #autoPan = () => {
    const { store } = this.args;
    if (!store.autoPanOnSelection || !this.#containerBounds) return;
    const [xMovement, yMovement] = calcAutoPan(this.#lastPointerPosition, this.#containerBounds, store.autoPanSpeed);
    void store.panBy({ x: xMovement ?? 0, y: yMovement ?? 0 }).then((panned) => {
      if (this.#selectionInProgress && panned) {
        this.#commitUserSelectionRect(this.#lastPointerPosition.x, this.#lastPointerPosition.y);
      }
      if (this.#autoPanStarted) this.#autoPanId = requestAnimationFrame(this.#autoPan);
    });
  };

  #cleanupAutoPan() {
    cancelAnimationFrame(this.#autoPanId);
    this.#autoPanId = 0;
    this.#autoPanStarted = false;
  }

  onPointerMove = (event: PointerEvent) => {
    const { store } = this.args;
    if (!this.hasActiveSelection) {
      store.emit('onPaneMouseMove', event);
      return;
    }
    const rect = store.userSelectionRect;
    if (!this.#containerBounds || !rect) return;

    const { x: mouseX, y: mouseY } = getEventPosition(event, this.#containerBounds);
    this.#lastPointerPosition = { x: mouseX, y: mouseY };

    if (!this.#selectionInProgress) {
      const screenStart = rendererPointToPoint({ x: rect.startX, y: rect.startY }, store.liveTransform);
      const requiredDistance = this.selectionKeyPressed ? 0 : store.paneDragThreshold;
      const distance = Math.hypot(mouseX - screenStart.x, mouseY - screenStart.y);
      if (distance <= requiredDistance) return;
      store.removeSelectedNodes();
      store.removeSelectedEdges();
      store.emit('onSelectionStart', event);
    }

    this.#selectionInProgress = true;
    if (!this.#autoPanStarted) {
      this.#autoPanStarted = true;
      this.#autoPan();
    }
    this.#commitUserSelectionRect(mouseX, mouseY);
  };

  onPointerUp = (event: PointerEvent) => {
    const { store } = this.args;
    if (!this.hasActiveSelection) {
      // a dragged connection dropped on the pane must not trigger a pane click
      if (event.target === this.container && store.connection.inProgress) {
        this.#connectionEndedOnPane = true;
      }
      return;
    }
    if (event.button !== 0 || !this.#selectionStarted) return;

    (event.target as Element)?.releasePointerCapture?.(event.pointerId);

    if (!store.userSelectionActive && store.userSelectionRect && event.target === this.container) {
      this.#paneClick(event);
    }

    store.userSelectionActive = false;
    store.userSelectionRect = null;

    // only a real selection drag (not a plain click) opens the selection box / emits selectionEnd
    if (this.#selectionInProgress) {
      store.nodesSelectionActive = this.#selectedNodeIds.size > 0;
      store.emit('onSelectionEnd', event);
    }
    if (this.selectionKeyPressed) {
      this.#selectionInProgress = false;
    }
    this.#selectionStarted = false;
    this.#cleanupAutoPan();
  };

  onPointerCancel = (event: PointerEvent) => {
    if (!this.hasActiveSelection) return;
    (event.target as Element)?.releasePointerCapture?.(event.pointerId);
    this.#cleanupAutoPan();
  };

  <template>
    <div
      class={{this.className}}
      {{CaptureElement this.setContainer}}
      {{on "click" this.onClick}}
      {{on "click" this.onClickCapture capture=true}}
      {{on "contextmenu" this.onContextMenu}}
      {{on "wheel" this.onWheel}}
      {{on "pointerenter" this.onPointerEnter}}
      {{on "pointerdown" this.onPointerDownCapture capture=true}}
      {{on "pointermove" this.onPointerMove}}
      {{on "pointerup" this.onPointerUp}}
      {{on "pointercancel" this.onPointerCancel}}
      {{on "pointerleave" this.onPointerLeave}}
    >
      {{yield}}
      {{#if @store.userSelectionActive}}
        {{#if @store.userSelectionRect}}
          <UserSelection @rect={{@store.userSelectionRect}} />
        {{/if}}
      {{/if}}
      {{#if this.showNodesSelection}}
        <NodesSelection @store={{@store}} />
      {{/if}}
    </div>
  </template>
}
