import { tracked, cached } from '@glimmer/tracking';
import { trackedMap } from '@ember/reactive/collections';
import {
  getNodesInside,
  isEdgeVisible,
  addChange,
  adoptUserNodes,
  calculateNodePosition,
  evaluateAbsolutePosition,
  getConnectionsFromLookup,
  getElementsToRemove,
  getEventPosition,
  getHostForElement,
  getNodeDimensions,
  getNodesBounds as getNodesBoundsSystem,
  getOverlappingArea,
  getSelectionChanges,
  handleExpandParent,
  isRectObject,
  nodeToRect,
  removeChange,
  replaceChange,
  selectionChange,
  snapPosition,
  ConnectionLineType,
  ConnectionMode,
  defaultAriaLabelConfig,
  defaultFitViewPadding,
  EdgeChangeset,
  errorMessages,
  fitViewport,
  getViewportForBounds,
  infiniteExtent,
  initialConnection,
  isEdgeBase,
  isMacOs,
  isNodeBase,
  mergeAriaLabelConfig,
  NodeChangeset,
  panBy as panBySystem,
  Position,
  XYHandle,
  PanOnScrollMode,
  pointToRendererPoint,
  rendererPointToPoint,
  SelectionMode,
  updateConnectionLookup,
  updateNodeInternals as updateNodeInternalsSystem,
  withResolvers,
  type AriaLabelConfig,
  type ConnectionLookup,
  type Connection,
  type ConnectionState,
  type FinalConnectionState,
  type HandleType,
  type IsValidConnection,
  type CoordinateExtent,
  type EdgeLookup,
  type HandleBounds,
  type InternalNodeUpdate,
  type NodeLookup,
  type NodeDragItem,
  type NodeOrigin,
  type PositionChange,
  type SelectionRect,
  type PanZoomInstance,
  type ParentLookup,
  type Rect,
  type SnapGrid,
  type Transform,
  type Viewport,
  type ViewportHelperFunctionOptions,
  type XYPosition,
  type ZIndexMode,
} from '@xyflow/system';
import type {
  DefaultEdgeOptions,
  Edge,
  EdgeTypes,
  EmberFlowOptions,
  FitViewOptions,
  InternalNode,
  KeyCode,
  Node,
  NodeTypes,
} from '../types.ts';

type ErrorCode = string;

export interface StartConnectionParams<NodeType extends Node = Node> {
  nodeId: string;
  handleId: string | null;
  type: HandleType;
  isValidConnection?: IsValidConnection | null;
  reconnectHandleType?: HandleType;
  onReconnectStart?: (event: MouseEvent | TouchEvent) => void;
  onReconnect?: (event: MouseEvent | TouchEvent, connection: Connection) => void;
  onReconnectEnd?: (event: MouseEvent | TouchEvent, connectionState: FinalConnectionState<InternalNode<NodeType>>) => void;
}
import { KeyPressTracker } from '../utils/key-press.ts';
import { trackedValues } from '../utils/tracked.ts';

type Callback = (...args: any[]) => unknown;

/** Options the sync step writes into tracked store fields (everything but nodes/edges/callbacks). */
const CONFIG_KEYS = [
  'nodeTypes',
  'edgeTypes',
  'minZoom',
  'maxZoom',
  'translateExtent',
  'nodeExtent',
  'nodeOrigin',
  'fitViewOptions',
  'selectionMode',
  'preventScrolling',
  'zoomOnScroll',
  'zoomOnPinch',
  'zoomOnDoubleClick',
  'panOnScroll',
  'panOnScrollSpeed',
  'panOnScrollMode',
  'panOnDrag',
  'paneDragThreshold',
  'selectionOnDrag',
  'onlyRenderVisibleElements',
  'nodesDraggable',
  'nodesConnectable',
  'nodesFocusable',
  'edgesFocusable',
  'edgesReconnectable',
  'elementsSelectable',
  'selectNodesOnDrag',
  'nodeDragThreshold',
  'snapToGrid',
  'snapGrid',
  'connectionMode',
  'connectionLineType',
  'connectionLineStyle',
  'connectionLineOptions',
  'defaultMarkerColor',
  'connectionRadius',
  'connectOnClick',
  'connectionDragThreshold',
  'connectionLineComponent',
  'isValidConnection',
  'defaultEdgeOptions',
  'elevateNodesOnSelect',
  'elevateEdgesOnSelect',
  'zIndexMode',
  'noDragClassName',
  'noWheelClassName',
  'noPanClassName',
  'deleteKeyCode',
  'selectionKeyCode',
  'multiSelectionKeyCode',
  'panActivationKeyCode',
  'zoomActivationKeyCode',
  'autoPanOnConnect',
  'autoPanOnNodeDrag',
  'autoPanOnNodeFocus',
  'autoPanOnSelection',
  'autoPanSpeed',
  'disableKeyboardA11y',
  'reconnectRadius',
  'forceColorMode',
  'onBeforeDelete',
] as const;

export type ConfigKey = (typeof CONFIG_KEYS)[number];
export { CONFIG_KEYS };

interface FitViewRequest {
  options?: FitViewOptions;
}

let flowCounter = 0;

/**
 * One store per flow. Plain class: tracked fields for what templates read, plain `Map`s for what
 * `@xyflow/system` mutates in hot paths (mirrored into tracked maps only for changed ids).
 *
 * Rule: tracked state is never written while rendering. Writes come from event callbacks,
 * ResizeObserver callbacks, modifiers (post-render) and user calls.
 */
export class FlowStore<NodeType extends Node = Node, EdgeType extends Edge = Edge> {
  readonly id: string;

  // ---- elements -------------------------------------------------------------------------------
  @tracked nodes: NodeType[] = [];
  @tracked edges: EdgeType[] = [];

  /** Tracked mirror of `systemNodeLookup`: per-key tags give per-node re-render granularity. */
  readonly nodeLookup = trackedMap<string, InternalNode<NodeType>>();
  readonly parentLookup = trackedMap<string, Map<string, InternalNode<NodeType>>>();
  readonly edgeLookup = trackedMap<string, EdgeType>();

  /** Lookups owned by `@xyflow/system` (mutated freely by adoption, measurement and dragging). */
  readonly systemNodeLookup: NodeLookup<InternalNode<NodeType>> = new Map();
  readonly systemParentLookup: ParentLookup<InternalNode<NodeType>> = new Map();
  readonly systemEdgeLookup: EdgeLookup<EdgeType> = new Map();
  readonly connectionLookup: ConnectionLookup = new Map();
  /** Bumped whenever `connectionLookup` changes, so readers of it can be tracked. */
  @tracked connectionRev = 0;
  #connectionRevCounter = 0;

  // ---- viewport -------------------------------------------------------------------------------
  /**
   * The rendered transform. During a pan or zoom gesture it is written once, when the gesture
   * ends (see `liveTransform`); read `liveTransform` in event handlers and helpers.
   */
  @tracked transform: Transform = [0, 0, 1];

  // ---- the pan / zoom fast path ---------------------------------------------------------------
  // Any tracked write makes Glimmer revalidate every rendered binding, and with a thousand nodes
  // that walk costs more than a frame. A gesture only moves the viewport layer and a few overlays,
  // so while one runs the transform is kept here, untracked, and those overlays are updated
  // directly by the `live-transform` modifier. `transform` is committed when the gesture ends.
  #liveTransform: Transform | null = null;
  #liveListeners = new Set<(transform: Transform) => void>();
  #gestureActive = false;
  /** `useViewport` boxes alive: they read the tracked transform, so they need it every frame. */
  trackedViewportReaders = 0;

  /** The transform as it is right now, also mid-gesture. Not tracked: for handlers and helpers. */
  get liveTransform(): Transform {
    const committed = this.transform;
    return this.#liveTransform ?? committed;
  }

  /** Call `listener` with each transform of a gesture (the fast path). Returns an unsubscribe. */
  onLiveTransform(listener: (transform: Transform) => void): () => void {
    this.#liveListeners.add(listener);
    return () => this.#liveListeners.delete(listener);
  }

  /** XYPanZoom started a gesture (wheel, drag, pinch, or an animated viewport change). */
  beginViewportGesture() {
    this.#gestureActive = true;
  }

  #commitTimer: ReturnType<typeof setTimeout> | undefined;

  /** XYPanZoom moved the viewport. */
  setTransform(transform: Transform) {
    if (this.#gestureActive && !this.onlyRenderVisibleElements && this.trackedViewportReaders === 0) {
      this.#liveTransform = transform;
      for (const listener of this.#liveListeners) listener(transform);
      // should the end of the gesture never arrive, commit once the viewport rests
      clearTimeout(this.#commitTimer);
      this.#commitTimer = setTimeout(() => this.#commitTransform(), 200);
    } else {
      this.#liveTransform = null;
      this.transform = transform;
    }
  }

  /** XYPanZoom ended the gesture: commit the transform for rendering. */
  endViewportGesture() {
    this.#gestureActive = false;
    this.#commitTransform();
  }

  #commitTransform() {
    clearTimeout(this.#commitTimer);
    const live = this.#liveTransform;
    if (live) {
      this.#liveTransform = null;
      this.transform = live;
    }
  }

  /** Untracked: the transform XYPanZoom starts from. */
  initialTransform: Transform = [0, 0, 1];
  @tracked width = 0;
  @tracked height = 0;
  @tracked panZoom: PanZoomInstance | null = null;
  @tracked domNode: HTMLDivElement | null = null;
  @tracked paneDragging = false;
  @tracked fitViewOnInit = false;
  @tracked fitViewOnInitDone = false;

  // ---- interaction state ----------------------------------------------------------------------
  @tracked connection: ConnectionState<InternalNode<NodeType>> = initialConnection;
  @tracked nodesSelectionActive = false;
  @tracked userSelectionActive = false;
  @tracked userSelectionRect: SelectionRect | null = null;
  /** The handle a click connection started from (connectOnClick), until it ends or is cancelled. */
  @tracked connectionClickStartHandle: HandleBounds | null = null;
  @tracked ariaLiveMessage = '';

  // ---- config (defaults from @xyflow/vue's store/state.ts, which matches React Flow) -------------
  @tracked nodeTypes: NodeTypes = {};
  @tracked edgeTypes: EdgeTypes = {};
  @tracked minZoom = 0.5;
  @tracked maxZoom = 2;
  @tracked translateExtent: CoordinateExtent = infiniteExtent;
  @tracked nodeExtent: CoordinateExtent = infiniteExtent;
  @tracked nodeOrigin: NodeOrigin = [0, 0];
  @tracked fitViewOptions: FitViewOptions<NodeType> | undefined = undefined;
  @tracked selectionMode: SelectionMode = SelectionMode.Full;
  @tracked preventScrolling = true;
  @tracked zoomOnScroll = true;
  @tracked zoomOnPinch = true;
  @tracked zoomOnDoubleClick = true;
  @tracked panOnScroll = false;
  @tracked panOnScrollSpeed = 0.5;
  @tracked panOnScrollMode: PanOnScrollMode = PanOnScrollMode.Free;
  @tracked panOnDrag: boolean | number[] = true;
  @tracked paneDragThreshold = 1;
  @tracked selectionOnDrag = false;
  @tracked onlyRenderVisibleElements = false;
  @tracked nodesDraggable = true;
  @tracked nodesConnectable = true;
  @tracked nodesFocusable = true;
  @tracked edgesFocusable = true;
  @tracked edgesReconnectable = true;
  @tracked elementsSelectable = true;
  @tracked selectNodesOnDrag = true;
  @tracked nodeDragThreshold = 1;
  @tracked snapToGrid = false;
  @tracked snapGrid: SnapGrid = [15, 15];
  @tracked connectionMode: ConnectionMode = ConnectionMode.Strict;
  @tracked connectionLineType: ConnectionLineType = ConnectionLineType.Bezier;
  @tracked connectionLineStyle: EmberFlowOptions['connectionLineStyle'] = undefined;
  @tracked connectionLineOptions: EmberFlowOptions['connectionLineOptions'] = undefined;
  @tracked defaultMarkerColor = '#b1b1b7';
  @tracked connectionRadius = 20;
  @tracked connectOnClick = true;
  @tracked connectionDragThreshold = 1;
  @tracked connectionLineComponent: EmberFlowOptions['connectionLineComponent'] = undefined;
  @tracked isValidConnection: EmberFlowOptions<NodeType, EdgeType>['isValidConnection'] = undefined;
  @tracked defaultEdgeOptions: DefaultEdgeOptions | undefined = undefined;
  @tracked elevateNodesOnSelect = true;
  @tracked elevateEdgesOnSelect = true;
  @tracked zIndexMode: ZIndexMode = 'basic';
  @tracked noDragClassName = 'nodrag';
  @tracked noWheelClassName = 'nowheel';
  @tracked noPanClassName = 'nopan';
  @tracked deleteKeyCode: KeyCode = 'Backspace';
  @tracked selectionKeyCode: KeyCode = 'Shift';
  @tracked multiSelectionKeyCode: KeyCode = isMacOs() ? 'Meta' : 'Control';
  @tracked panActivationKeyCode: KeyCode = 'Space';
  @tracked zoomActivationKeyCode: KeyCode = isMacOs() ? 'Meta' : 'Control';
  @tracked autoPanOnConnect = true;
  @tracked autoPanOnNodeDrag = true;
  @tracked autoPanOnNodeFocus = true;
  @tracked autoPanOnSelection = true;
  @tracked autoPanSpeed = 15;
  @tracked disableKeyboardA11y = false;
  @tracked reconnectRadius = 10;
  @tracked forceColorMode: EmberFlowOptions['forceColorMode'] = undefined;
  @tracked onBeforeDelete: EmberFlowOptions<NodeType, EdgeType>['onBeforeDelete'] = undefined;
  @tracked ariaLabelConfig: AriaLabelConfig = defaultAriaLabelConfig;
  @tracked defaultViewport: Viewport = { x: 0, y: 0, zoom: 1 };

  /** Callback args (`onNodesChange`, `onMove`, ...). Not tracked: they are only called, never rendered. */
  callbacks: Record<string, Callback | undefined> = {};
  /** Whether nodes/edges are controlled (`@nodes` + `@onNodesChange`) or managed by the store. */
  nodesControlled = false;
  edgesControlled = false;
  /** Created by `<EmberFlowProvider>`: an `<EmberFlow>` inside adopts it instead of making its own. */
  providedByProvider = false;

  /** Key trackers for the configurable key codes; `pressed` on each is tracked. */
  keys!: {
    selection: KeyPressTracker;
    multiSelection: KeyPressTracker;
    pan: KeyPressTracker;
    zoom: KeyPressTracker;
    delete: KeyPressTracker;
  };

  /** Set once the user pans/zooms; stops the initial `fitView` from re-fitting. */
  userMovedViewport = false;

  #fitViewQueued: FitViewRequest | false = false;
  #fitViewResolver: ReturnType<typeof withResolvers<boolean>> | null = null;
  #latestFitViewId = 0;

  constructor(options: EmberFlowOptions<NodeType, EdgeType> = {}) {
    this.id = options.id ?? `${++flowCounter}`;
    this.nodesControlled = Boolean(options.nodes && options.onNodesChange);
    this.edgesControlled = Boolean(options.edges && options.onEdgesChange);
    this.applyOptions(options, {});
    this.#appliedOptions = options;
    this.fitViewOnInit = Boolean(options.fitView);
    const { x = 0, y = 0, zoom = 1 } = options.defaultViewport ?? {};
    this.defaultViewport = { x, y, zoom };
    this.initialTransform = options.viewport
      ? [options.viewport.x, options.viewport.y, options.viewport.zoom]
      : [x, y, zoom];
    this.transform = this.initialTransform;
    this.keys = {
      selection: new KeyPressTracker(this.selectionKeyCode),
      multiSelection: new KeyPressTracker(this.multiSelectionKeyCode),
      pan: new KeyPressTracker(this.panActivationKeyCode),
      zoom: new KeyPressTracker(this.zoomActivationKeyCode),
      delete: new KeyPressTracker(this.deleteKeyCode, { actInsideInputWithModifier: false }),
    };
    this.keys.delete.onChange((pressed) => {
      if (!pressed) return;
      // through deleteElements so `onBeforeDelete` can cancel, confirm or filter
      void this.deleteElements({ nodes: this.getSelectedNodes(), edges: this.getSelectedEdges() });
      this.nodesSelectionActive = false;
    });
  }

  /** The multi-selection key (Meta on macOS, Control elsewhere) is held. */
  get multiSelectionActive(): boolean {
    return this.keys.multiSelection.pressed;
  }

  #syncKeyTrackers() {
    if (!this.keys) return;
    this.keys.selection.update(this.selectionKeyCode);
    this.keys.multiSelection.update(this.multiSelectionKeyCode);
    this.keys.pan.update(this.panActivationKeyCode);
    this.keys.zoom.update(this.zoomActivationKeyCode);
    this.keys.delete.update(this.deleteKeyCode);
  }

  // ============================================================================================
  // Options (args -> store). Called with the full resolved options on every arg change.
  // ============================================================================================

  /** The options last applied (by the constructor, `adopt` or `syncOptions`). */
  #appliedOptions: EmberFlowOptions<NodeType, EdgeType> | null = null;
  /** Set by the owning `<EmberFlow>`: its current args, read on demand. */
  optionsSource: (() => EmberFlowOptions<NodeType, EdgeType>) | null = null;

  /** Apply the owner's args where they differ from what was applied last. */
  syncOptions(options: EmberFlowOptions<NodeType, EdgeType>) {
    const prev = this.#appliedOptions;
    if (prev === options) return;
    this.#appliedOptions = options;
    if (prev) this.applyOptions(options, prev);
  }

  /**
   * Controlled flows: the owner usually answers `onNodesChange` by setting `@nodes` right away.
   * Reading the args now (they are lazy) and applying them here lets the change and its effect
   * land in one render, instead of a render for the new args and a second one after the sync
   * modifier copies them into the store.
   */
  #pullOptions() {
    const source = this.optionsSource;
    if (source) this.syncOptions(source());
  }

  /**
   * An `<EmberFlow>` inside `<EmberFlowProvider>` takes this store over. Its config applies now (the
   * flow's own children have not rendered yet); its `@nodes` / `@edges` apply after render, through
   * the first sync, because components beside the flow may already have read the provider's
   * elements in this render. Returns the options to treat as already applied.
   */
  adopt(options: EmberFlowOptions<NodeType, EdgeType>): EmberFlowOptions<NodeType, EdgeType> {
    const { nodes: _nodes, edges: _edges, ...config } = options;
    this.nodesControlled = Boolean(options.nodes && options.onNodesChange);
    this.edgesControlled = Boolean(options.edges && options.onEdgesChange);
    this.applyOptions(config, {});
    this.#appliedOptions = config;
    if (options.fitView) this.fitViewOnInit = true;
    const viewport = options.viewport ?? options.defaultViewport;
    if (viewport) {
      const { x = 0, y = 0, zoom = 1 } = viewport;
      if (options.defaultViewport) this.defaultViewport = { x, y, zoom };
      this.initialTransform = [x, y, zoom];
      this.transform = this.initialTransform;
    } else {
      // remounting inside the same provider keeps the viewport the user left
      this.initialTransform = this.transform;
    }
    return config;
  }

  /** The adopting `<EmberFlow>` was torn down: drop what belonged to its DOM, keep the state. */
  release() {
    this.optionsSource = null;
    this.panZoom = null;
    this.fitViewOnInitDone = false;
  }

  applyOptions(next: EmberFlowOptions<NodeType, EdgeType>, prev: EmberFlowOptions<NodeType, EdgeType>) {
    const self = this as unknown as Record<string, unknown>;

    for (const key of CONFIG_KEYS) {
      const value = next[key];
      // compare with the previous options only: reading the tracked field before writing it would be
      // a read-then-write in one computation when this runs from the constructor (during render)
      if (value !== undefined && value !== prev[key]) {
        self[key] = value;
        if (key === 'minZoom' || key === 'maxZoom') {
          this.panZoom?.setScaleExtent([this.minZoom, this.maxZoom]);
        } else if (key === 'translateExtent') {
          this.panZoom?.setTranslateExtent(this.translateExtent);
        }
      }
    }

    // controlled viewport (React Flow's `viewport` prop): later changes move the pane
    if (next.viewport && next.viewport !== prev.viewport && Object.keys(prev).length) {
      // a sync transform skips onTransformChange: the owner of the viewport sets the store's copy
      const { x, y, zoom } = next.viewport;
      this.#liveTransform = null;
      this.transform = [x, y, zoom];
      this.panZoom?.syncViewport(next.viewport);
    }

    if (next.ariaLabelConfig !== prev.ariaLabelConfig && next.ariaLabelConfig) {
      this.ariaLabelConfig = mergeAriaLabelConfig(next.ariaLabelConfig);
    }

    this.#syncKeyTrackers();

    const callbacks: Record<string, Callback | undefined> = {};
    for (const [key, value] of Object.entries(next)) {
      if (key.startsWith('on') && typeof value === 'function') {
        callbacks[key] = value as Callback;
      }
    }
    this.callbacks = callbacks;

    const nodeExtentChanged = next.nodeExtent !== prev.nodeExtent || next.nodeOrigin !== prev.nodeOrigin;

    // edges are validated against nodes, so nodes go first
    if (next.nodes !== undefined && next.nodes !== prev.nodes) {
      this.commitNodes(next.nodes);
    } else if (nodeExtentChanged && prev !== next && Object.keys(prev).length) {
      this.commitNodes(this.nodes, false);
    }

    if (next.edges !== undefined && next.edges !== prev.edges) {
      this.commitEdges(next.edges);
    }
  }

  // ============================================================================================
  // Commit layer: the single write path for nodes and edges (port of @xyflow/vue store/commit.ts)
  // ============================================================================================

  commitNodes(nodes: NodeType[], checkEquality = true) {
    const validNodes: NodeType[] = [];
    const seen = new Set<string>();
    for (const [i, node] of nodes.entries()) {
      if (!isNodeBase(node)) {
        this.emitError('016', `Node is invalid (id: ${(node as { id?: string })?.id ?? `index ${i}`})`);
        continue;
      }
      if (seen.has(node.id)) {
        this.emitError('015', `Duplicate node id "${node.id}"`);
      }
      seen.add(node.id);
      validNodes.push(node);
    }

    const { hasSelectedNodes, updatedNodes } = adoptUserNodes(
      validNodes,
      this.systemNodeLookup,
      this.systemParentLookup,
      {
        nodeOrigin: this.nodeOrigin,
        nodeExtent: this.nodeExtent,
        elevateNodesOnSelect: this.elevateNodesOnSelect,
        zIndexMode: this.zIndexMode,
        checkEquality,
      },
    );

    this.nodes = validNodes;
    if (this.nodesSelectionActive && !hasSelectedNodes) {
      this.nodesSelectionActive = false;
    }

    this.syncLookups(updatedNodes);
    this.#scheduleSelectionCheck();

    if (this.#fitViewQueued && this.nodesInitialized) {
      void this.#resolveFitView();
    }
  }

  commitEdges(edges: EdgeType[]) {
    const seen = new Set<string>();
    const valid: EdgeType[] = [];
    for (const edge of edges) {
      if (!isEdgeBase(edge)) {
        this.emitError('016', `Edge is invalid`);
        continue;
      }
      if (seen.has(edge.id)) {
        this.emitError('015', `Duplicate edge id "${edge.id}"`);
      }
      seen.add(edge.id);
      valid.push(edge);
    }

    this.edges = valid;

    const { updatedEdges } = updateConnectionLookup(this.connectionLookup, this.systemEdgeLookup, valid);

    for (const id of updatedEdges) {
      const edge = this.systemEdgeLookup.get(id);
      if (edge) {
        this.edgeLookup.set(id, edge);
      } else {
        this.edgeLookup.delete(id);
      }
    }

    if (updatedEdges.size) {
      this.connectionRev = ++this.#connectionRevCounter;
    }
    this.#scheduleSelectionCheck();
  }

  /**
   * What was last written into the tracked lookups. Comparing against these plain maps (instead of
   * reading the tracked ones) keeps the commit layer from consuming tags it is about to dirty.
   */
  #nodeMirror = new Map<string, InternalNode<NodeType>>();
  #parentMirror = new Map<string, Map<string, InternalNode<NodeType>>>();

  /** Mirror the system lookups into the tracked ones, touching only entries that changed. */
  syncLookups(updatedNodes?: Set<string>) {
    const mirror = this.#nodeMirror;
    const write = (id: string, internal: InternalNode<NodeType> | undefined) => {
      if (!internal) {
        if (mirror.delete(id)) this.nodeLookup.delete(id);
      } else if (mirror.get(id) !== internal) {
        mirror.set(id, internal);
        this.nodeLookup.set(id, internal);
      }
    };

    if (updatedNodes) {
      for (const id of updatedNodes) write(id, this.systemNodeLookup.get(id));
    } else {
      for (const [id, internal] of this.systemNodeLookup) write(id, internal);
      for (const id of [...mirror.keys()]) {
        if (!this.systemNodeLookup.has(id)) write(id, undefined);
      }
    }

    const parents = this.#parentMirror;
    for (const [parentId, children] of this.systemParentLookup) {
      const prev = parents.get(parentId);
      if (!prev || !sameEntries(prev, children)) {
        const copy = new Map(children);
        parents.set(parentId, copy);
        this.parentLookup.set(parentId, copy);
      }
    }
    for (const parentId of [...parents.keys()]) {
      if (!this.systemParentLookup.has(parentId)) {
        parents.delete(parentId);
        this.parentLookup.delete(parentId);
      }
    }
  }

  // ============================================================================================
  // Changes: controlled flows hand them to @onNodesChange; managed flows apply them here.
  // ============================================================================================

  triggerNodesChange(changes: NodeChangeset<NodeType>) {
    if (changes.isEmpty()) return;
    const onNodesChange = this.callbacks['onNodesChange'];
    if (this.nodesControlled && onNodesChange) {
      onNodesChange(changes);
      this.#pullOptions();
      return;
    }
    onNodesChange?.(changes);
    const next = changes.applyTo(this.nodes);
    this.commitNodes(next);
    this.callbacks['onNodesUpdate']?.(next);
  }

  triggerEdgesChange(changes: EdgeChangeset<EdgeType>) {
    if (changes.isEmpty()) return;
    const onEdgesChange = this.callbacks['onEdgesChange'];
    if (this.edgesControlled && onEdgesChange) {
      onEdgesChange(changes);
      this.#pullOptions();
      return;
    }
    onEdgesChange?.(changes);
    const next = changes.applyTo(this.edges);
    this.commitEdges(next);
    this.callbacks['onEdgesUpdate']?.(next);
  }


  // ============================================================================================
  // Subscriptions (useOnViewportChange / useOnSelectionChange)
  // ============================================================================================

  #listeners = {
    viewport: new Set<{ onStart?: (v: Viewport) => void; onChange?: (v: Viewport) => void; onEnd?: (v: Viewport) => void }>(),
    selection: new Set<{ onChange: (params: { nodes: NodeType[]; edges: EdgeType[] }) => void }>(),
  };

  subscribe(kind: 'viewport', handlers: { onStart?: (v: Viewport) => void; onChange?: (v: Viewport) => void; onEnd?: (v: Viewport) => void }): () => void;
  subscribe(kind: 'selection', handlers: { onChange: (params: { nodes: NodeType[]; edges: EdgeType[] }) => void }): () => void;
  subscribe(kind: 'viewport' | 'selection', handlers: any): () => void {
    const set = this.#listeners[kind] as Set<unknown>;
    set.add(handlers);
    if (kind === 'selection') this.#scheduleSelectionCheck(true);
    return () => set.delete(handlers);
  }

  /** Called by the pan/zoom layer. */
  notifyViewport(phase: 'start' | 'change' | 'end', viewport: Viewport) {
    const name = phase === 'start' ? 'onStart' : phase === 'change' ? 'onChange' : 'onEnd';
    for (const handlers of this.#listeners.viewport) handlers[name]?.(viewport);
  }

  #selectionKey: string | null = null;
  #selectionCheckQueued = false;
  #selectionForce = false;

  /** React's SelectionListener: report when the set of selected nodes or edges changes. */
  #scheduleSelectionCheck(force = false) {
    this.#selectionForce ||= force;
    if (this.#selectionCheckQueued) return;
    this.#selectionCheckQueued = true;
    queueMicrotask(() => {
      this.#selectionCheckQueued = false;
      const hasListeners = this.callbacks['onSelectionChange'] || this.#listeners.selection.size > 0;
      if (!hasListeners) {
        this.#selectionKey = null;
        return;
      }
      const nodes: NodeType[] = [];
      for (const node of this.systemNodeLookup.values()) {
        if (node.selected) nodes.push(node.internals.userNode);
      }
      const edges: EdgeType[] = [];
      for (const edge of this.systemEdgeLookup.values()) {
        if (edge.selected) edges.push(edge);
      }
      const key = `${nodes.map((n) => n.id).join('\u0000')}\u0001${edges.map((e) => e.id).join('\u0000')}`;
      if (key === this.#selectionKey && !this.#selectionForce) return;
      this.#selectionKey = key;
      this.#selectionForce = false;
      const params = { nodes, edges };
      this.callbacks['onSelectionChange']?.(params);
      for (const handlers of this.#listeners.selection) handlers.onChange(params);
    });
  }

  // ============================================================================================
  // Measurement
  // ============================================================================================

  updateNodeInternals(updates: Map<string, InternalNodeUpdate>) {
    if (!this.domNode) return;

    const { changes, updatedInternals, updatedNodes } = updateNodeInternalsSystem(
      updates,
      this.systemNodeLookup,
      this.systemParentLookup,
      this.domNode,
      this.nodeOrigin,
      this.nodeExtent,
      this.zIndexMode,
    );

    if (updatedInternals) {
      this.syncLookups(updatedNodes);
    }

    if (changes.length) {
      this.triggerNodesChange(new NodeChangeset<NodeType>(changes as never));
    }

    if (this.#fitViewQueued && this.nodesInitialized) {
      void this.#resolveFitView();
    }
  }

  // ============================================================================================
  // Getters
  // ============================================================================================

  get viewport(): Viewport {
    const [x, y, zoom] = this.transform;
    return { x, y, zoom };
  }

  #prevNodeIds: string[] = [];
  /** Node ids in render order; the same array while membership is unchanged (no re-diff on drag). */
  @cached
  get nodeIds(): string[] {
    return stableIds(this.nodes, this.#prevNodeIds, (ids) => (this.#prevNodeIds = ids));
  }

  #prevEdgeIds: string[] = [];
  @cached
  get edgeIds(): string[] {
    return stableIds(this.edges, this.#prevEdgeIds, (ids) => (this.#prevEdgeIds = ids));
  }

  #prevVisibleNodeIds: string[] = [];
  /**
   * The node ids the renderer mounts: all of them, or with `onlyRenderVisibleElements` the ones
   * overlapping the pane (plus unmeasured and dragging nodes, as in React Flow).
   */
  @cached
  get visibleNodeIds(): string[] {
    if (!this.onlyRenderVisibleElements) return this.nodeIds;
    // a plain copy read key by key: per-entry tags, so a moved node re-runs this
    const lookup = new Map<string, InternalNode<NodeType>>();
    for (const id of this.nodeLookup.keys()) lookup.set(id, this.nodeLookup.get(id)!);
    const visible = getNodesInside(lookup, { x: 0, y: 0, width: this.width, height: this.height }, this.transform, true);
    return stableIds(visible, this.#prevVisibleNodeIds, (ids) => (this.#prevVisibleNodeIds = ids));
  }

  #prevVisibleEdgeIds: string[] = [];
  /** The edge ids the renderer mounts; with `onlyRenderVisibleElements`, those whose bounds meet the pane. */
  @cached
  get visibleEdgeIds(): string[] {
    if (!this.onlyRenderVisibleElements) return this.edgeIds;
    const visible: EdgeType[] = [];
    const { width, height, transform } = this;
    if (width && height) {
      for (const edge of this.edges) {
        const sourceNode = this.nodeLookup.get(edge.source);
        const targetNode = this.nodeLookup.get(edge.target);
        if (sourceNode && targetNode && isEdgeVisible({ sourceNode, targetNode, width, height, transform })) {
          visible.push(edge);
        }
      }
    }
    return stableIds(visible, this.#prevVisibleEdgeIds, (ids) => (this.#prevVisibleEdgeIds = ids));
  }

  /** All visible nodes are measured and have handle bounds. */
  get nodesInitialized(): boolean {
    const lookup = this.nodeLookup;
    if (lookup.size === 0) return false;
    for (const node of trackedValues(lookup)) {
      if (!node.hidden && (node.internals.handleBounds === undefined || !node.measured?.width || !node.measured?.height)) {
        return false;
      }
    }
    return true;
  }

  get viewportInitialized(): boolean {
    return Boolean(this.panZoom && this.width && this.height);
  }

  getNode = (id: string): NodeType | undefined => this.nodeLookup.get(id)?.internals.userNode;

  getInternalNode = (id: string): InternalNode<NodeType> | undefined => this.nodeLookup.get(id);

  getEdge = (id: string): EdgeType | undefined => this.edgeLookup.get(id);

  getNodes = (): NodeType[] => this.nodes;

  getEdges = (): EdgeType[] => this.edges;

  // ============================================================================================
  // Instance actions (subset for M1; the rest lands with the milestones that need them)
  // ============================================================================================

  /**
   * React Flow semantics: managed flows take the new array; controlled flows receive the diff as
   * `add` / `replace` / `remove` changes in `@onNodesChange`.
   */
  setNodes = (nodes: NodeType[] | ((nodes: NodeType[]) => NodeType[])) => {
    const next = typeof nodes === 'function' ? nodes(this.nodes) : nodes;
    if (this.nodesControlled) {
      const changes = getElementsDiffChanges(next, this.systemNodeLookup);
      this.triggerNodesChange(new NodeChangeset<NodeType>(changes as never));
      return;
    }
    this.commitNodes(next);
    this.callbacks['onNodesUpdate']?.(next);
  };

  setEdges = (edges: EdgeType[] | ((edges: EdgeType[]) => EdgeType[])) => {
    const next = typeof edges === 'function' ? edges(this.edges) : edges;
    if (this.edgesControlled) {
      const changes = getElementsDiffChanges(next, this.systemEdgeLookup);
      this.triggerEdgesChange(new EdgeChangeset<EdgeType>(changes as never));
      return;
    }
    this.commitEdges(next);
    this.callbacks['onEdgesUpdate']?.(next);
  };

  addNodes = (payload: NodeType | NodeType[]) => {
    const newNodes = Array.isArray(payload) ? payload : [payload];
    this.setNodes((nodes) => [...nodes, ...newNodes]);
  };

  addEdges = (payload: EdgeType | EdgeType[]) => {
    const newEdges = Array.isArray(payload) ? payload : [payload];
    this.setEdges((edges) => [...edges, ...newEdges]);
  };

  updateNode = (
    id: string,
    nodeUpdate: Partial<NodeType> | ((node: NodeType) => Partial<NodeType>),
    options: { replace?: boolean } = { replace: false },
  ) => {
    this.setNodes((nodes) =>
      nodes.map((node) => {
        if (node.id !== id) return node;
        const nextNode = typeof nodeUpdate === 'function' ? nodeUpdate(node) : nodeUpdate;
        return options.replace && isNodeBase(nextNode) ? (nextNode as NodeType) : ({ ...node, ...nextNode } as NodeType);
      }),
    );
  };

  updateNodeData = (
    id: string,
    dataUpdate: Partial<NodeType['data']> | ((node: NodeType) => Partial<NodeType['data']>),
    options: { replace?: boolean } = { replace: false },
  ) => {
    this.updateNode(
      id,
      (node) => {
        const nextData = typeof dataUpdate === 'function' ? dataUpdate(node) : dataUpdate;
        return options.replace
          ? ({ ...node, data: nextData } as NodeType)
          : ({ ...node, data: { ...node.data, ...nextData } } as NodeType);
      },
      options,
    );
  };

  updateEdge = (
    id: string,
    edgeUpdate: Partial<EdgeType> | ((edge: EdgeType) => Partial<EdgeType>),
    options: { replace?: boolean } = { replace: false },
  ) => {
    this.setEdges((edges) =>
      edges.map((edge) => {
        if (edge.id !== id) return edge;
        const nextEdge = typeof edgeUpdate === 'function' ? edgeUpdate(edge) : edgeUpdate;
        return options.replace && isEdgeBase(nextEdge) ? (nextEdge as EdgeType) : ({ ...edge, ...nextEdge } as EdgeType);
      }),
    );
  };

  updateEdgeData = (
    id: string,
    dataUpdate: Partial<NonNullable<EdgeType['data']>> | ((edge: EdgeType) => Partial<NonNullable<EdgeType['data']>>),
    options: { replace?: boolean } = { replace: false },
  ) => {
    this.updateEdge(
      id,
      (edge) => {
        const nextData = typeof dataUpdate === 'function' ? dataUpdate(edge) : dataUpdate;
        return options.replace
          ? ({ ...edge, data: nextData } as EdgeType)
          : ({ ...edge, data: { ...edge.data, ...nextData } } as EdgeType);
      },
      options,
    );
  };

  getNodeConnections = ({ type, handleId, nodeId }: { type?: 'source' | 'target'; handleId?: string | null; nodeId: string }) =>
    getConnectionsFromLookup(this.connectionLookup, { nodeId, type, handleId });

  /** @deprecated use `getNodeConnections` */
  getHandleConnections = ({ type, id, nodeId }: { type: 'source' | 'target'; id?: string | null; nodeId: string }) =>
    Array.from(this.connectionLookup.get(`${nodeId}-${type}${id ? `-${id}` : ''}`)?.values() ?? []);

  // ============================================================================================
  // Connections (port of @xyflow/vue composables/useHandle.ts)
  // ============================================================================================

  updateConnection = (connection: ConnectionState<InternalNode<NodeType>>) => {
    this.connection = connection;
  };

  cancelConnection = () => {
    this.connection = initialConnection;
  };

  #isValidConnection(own?: IsValidConnection | null): IsValidConnection | undefined {
    return (own || this.isValidConnection || undefined) as IsValidConnection | undefined;
  }

  /** Drag-to-connect from a handle (or a reconnect anchor, with `reconnectHandleType`). */
  startConnection(event: MouseEvent | TouchEvent, params: StartConnectionParams<NodeType>) {
    const handleDomNode = event.currentTarget as Element | null;
    if (!handleDomNode || !this.domNode) return;
    const { reconnectHandleType, onReconnectStart, onReconnect, onReconnectEnd } = params;

    XYHandle.onPointerDown(event, {
      autoPanOnConnect: this.autoPanOnConnect,
      connectionMode: this.connectionMode,
      connectionRadius: this.connectionRadius,
      domNode: this.domNode,
      handleId: params.handleId,
      nodeId: params.nodeId,
      isTarget: params.type === 'target',
      nodeLookup: this.systemNodeLookup as never,
      lib: 'ember',
      flowId: this.id,
      edgeUpdaterType: reconnectHandleType,
      autoPanSpeed: this.autoPanSpeed,
      dragThreshold: this.connectionDragThreshold,
      handleDomNode,
      panBy: this.panBy,
      isValidConnection: this.#isValidConnection(params.isValidConnection),
      getTransform: () => this.liveTransform,
      getFromHandle: () => (this.connection.inProgress ? this.connection.fromHandle : null),
      updateConnection: this.updateConnection as never,
      cancelConnection: this.cancelConnection,
      onConnectStart: (evt, startParams) => {
        this.emit('onConnectStart', { event: evt, ...startParams });
        if (reconnectHandleType) onReconnectStart?.(evt);
      },
      onConnect: (connection) => {
        if (onReconnect) onReconnect(event, connection);
        else this.emit('onConnect', connection);
      },
      onConnectEnd: (evt, connectionState) => {
        this.emit('onConnectEnd', { event: evt, connectionState });
        if (reconnectHandleType) onReconnectEnd?.(evt, connectionState as never);
      },
    });
  }

  /** Click-to-connect (`connectOnClick`): the first click starts, a click on another handle ends. */
  clickConnect(event: MouseEvent, params: { nodeId: string; handleId: string | null; type: HandleType; isValidConnection?: IsValidConnection | null }) {
    if (!this.connectOnClick) return;
    const { nodeId, handleId, type } = params;

    if (!this.connectionClickStartHandle) {
      this.emit('onClickConnectStart', { event, nodeId, handleId, handleType: type });
      this.connectionClickStartHandle = {
        nodeId,
        type,
        id: handleId,
        position: Position.Top,
        width: 0,
        height: 0,
        ...getEventPosition(event),
      };
      return;
    }

    const node = this.getNode(nodeId);
    if (node && (node.connectable ?? this.nodesConnectable) === false) return;

    const result = XYHandle.isValid(event, {
      handle: { nodeId, id: handleId, type },
      connectionMode: this.connectionMode,
      fromNodeId: this.connectionClickStartHandle.nodeId,
      fromHandleId: this.connectionClickStartHandle.id ?? null,
      fromType: this.connectionClickStartHandle.type,
      isValidConnection: this.#isValidConnection(params.isValidConnection),
      doc: getHostForElement(event.target as HTMLElement),
      lib: 'ember',
      flowId: this.id,
      nodeLookup: this.systemNodeLookup as never,
    });

    const isOwnHandle = result.connection?.source === result.connection?.target;
    if (result.isValid && result.connection && !isOwnHandle) this.emit('onConnect', result.connection);

    const fromHandle = this.connectionClickStartHandle;
    const fromNode = this.getInternalNode(fromHandle.nodeId);
    const toHandle = result.toHandle;
    const pointer = getEventPosition(event);
    const connectionState: FinalConnectionState<InternalNode<NodeType>> = fromNode
      ? {
          isValid: result.isValid,
          from: { x: fromHandle.x, y: fromHandle.y },
          fromHandle: { ...fromHandle, width: 0, height: 0 },
          fromPosition: fromHandle.position,
          fromNode,
          to: toHandle ? { x: toHandle.x, y: toHandle.y } : pointer,
          toHandle: toHandle ? { ...toHandle, width: 0, height: 0 } : null,
          toPosition: toHandle?.position ?? null,
          toNode: toHandle ? (this.getInternalNode(toHandle.nodeId) ?? null) : null,
          pointer,
        }
      : {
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

    this.emit('onClickConnectEnd', { event, connectionState });
    this.connectionClickStartHandle = null;
  }

  panBy = (delta: XYPosition) =>
    panBySystem({
      delta,
      panZoom: this.panZoom,
      transform: this.liveTransform,
      translateExtent: this.translateExtent,
      width: this.width,
      height: this.height,
    });

  zoomIn = async (options?: ViewportHelperFunctionOptions) => (this.panZoom ? this.panZoom.scaleBy(1.2, options) : false);

  zoomOut = async (options?: ViewportHelperFunctionOptions) =>
    this.panZoom ? this.panZoom.scaleBy(1 / 1.2, options) : false;

  zoomTo = async (zoomLevel: number, options?: ViewportHelperFunctionOptions) =>
    this.panZoom ? this.panZoom.scaleTo(zoomLevel, options) : false;

  getZoom = () => this.liveTransform[2];

  setViewport = async (viewport: Partial<Viewport>, options?: ViewportHelperFunctionOptions) => {
    if (!this.panZoom) return false;
    const [x, y, zoom] = this.liveTransform;
    return this.panZoom.setViewport({ x: viewport.x ?? x, y: viewport.y ?? y, zoom: viewport.zoom ?? zoom }, options);
  };

  getViewport = (): Viewport => {
    const [x, y, zoom] = this.liveTransform;
    return { x, y, zoom };
  };

  setCenter = async (x: number, y: number, options?: ViewportHelperFunctionOptions & { zoom?: number }) => {
    if (!this.panZoom) return false;
    const nextZoom = options?.zoom !== undefined ? options.zoom : this.maxZoom;
    return this.panZoom.setViewport(
      { x: this.width / 2 - x * nextZoom, y: this.height / 2 - y * nextZoom, zoom: nextZoom },
      options,
    );
  };

  fitBounds = async (bounds: Rect, options?: ViewportHelperFunctionOptions & { padding?: number }) => {
    if (!this.panZoom) return false;
    const viewport = getViewportForBounds(
      bounds,
      this.width,
      this.height,
      this.minZoom,
      this.maxZoom,
      options?.padding ?? defaultFitViewPadding,
    );
    return this.panZoom.setViewport(viewport, options);
  };

  /**
   * React Flow semantics: a `fitView` queued or running shares one promise with later calls; it
   * settles when the last fit ends (true) or is interrupted (false).
   */
  /** Toggles dragging, connecting and selecting together (the Controls lock button). */
  setInteractive = (isInteractive: boolean) => {
    this.nodesDraggable = isInteractive;
    this.nodesConnectable = isInteractive;
    this.elementsSelectable = isInteractive;
  };

  fitView = (options?: FitViewOptions<NodeType>): Promise<boolean> => {
    if (!this.panZoom) {
      return Promise.resolve(false);
    }
    const resolver = this.#fitViewResolver ?? withResolvers<boolean>();
    this.#fitViewResolver = resolver;
    this.#fitViewQueued = { options: options as FitViewOptions };

    // Let a same-tick node commit settle it against fresh geometry; otherwise resolve it now.
    queueMicrotask(() => {
      if (this.#fitViewQueued && (this.nodeLookup.size === 0 || this.nodesInitialized)) {
        void this.#resolveFitView();
      }
    });

    return resolver.promise;
  };

  async #resolveFitView() {
    const request = this.#fitViewQueued;
    this.#fitViewQueued = false;
    if (!request) return;

    const resolver = this.#fitViewResolver;
    if (!this.panZoom) {
      resolver?.resolve(false);
      this.#fitViewResolver = null;
      return;
    }

    const fitViewId = ++this.#latestFitViewId;
    const { options } = request;
    const ended = await fitViewport(
      {
        nodes: this.systemNodeLookup,
        width: this.width,
        height: this.height,
        panZoom: this.panZoom,
        minZoom: this.minZoom,
        maxZoom: this.maxZoom,
      },
      {
        padding: options?.padding,
        duration: options?.duration,
        ease: options?.ease,
        interpolate: options?.interpolate,
        minZoom: options?.minZoom,
        maxZoom: options?.maxZoom,
        ...(options?.includeHiddenNodes ? { includeHiddenNodes: true } : {}),
        ...(options?.nodes?.length ? { nodes: options.nodes } : {}),
      } as never,
    );

    // a newer fitView started while this one ran: it settles the shared promise
    if (fitViewId !== this.#latestFitViewId) return;

    resolver?.resolve(ended);
    if (this.#fitViewResolver === resolver) {
      this.#fitViewResolver = null;
    }
  }

  screenToFlowPosition = (position: XYPosition, options: { snapToGrid?: boolean } = {}): XYPosition => {
    if (!this.domNode) return position;
    const { x: domX, y: domY } = this.domNode.getBoundingClientRect();
    return pointToRendererPoint(
      { x: position.x - domX, y: position.y - domY },
      this.liveTransform,
      options.snapToGrid ?? this.snapToGrid,
      this.snapGrid,
    );
  };

  flowToScreenPosition = (position: XYPosition): XYPosition => {
    if (!this.domNode) return position;
    const { x: domX, y: domY } = this.domNode.getBoundingClientRect();
    const rendererPosition = rendererPointToPoint(position, this.liveTransform);
    return { x: rendererPosition.x + domX, y: rendererPosition.y + domY };
  };

  toObject = () => ({
    nodes: this.nodes.map((node) => ({ ...node })),
    edges: this.edges.map((edge) => ({ ...edge })),
    viewport: this.viewport,
  });


  // ============================================================================================
  // Selection (port of @xyflow/vue store/actions.ts)
  // ============================================================================================

  getSelectedNodes = (): NodeType[] => this.nodes.filter((node) => node.selected);

  getSelectedEdges = (): EdgeType[] => this.edges.filter((edge) => edge.selected);

  addSelectedNodes = (nodes: Array<{ id: string }>) => {
    const nodeChanges = new NodeChangeset<NodeType>();
    if (this.multiSelectionActive) {
      for (const node of nodes) nodeChanges.add(selectionChange(node.id, true));
      this.triggerNodesChange(nodeChanges);
      return;
    }
    const edgeChanges = new EdgeChangeset<EdgeType>();
    nodeChanges.add(getSelectionChanges(this.systemNodeLookup, new Set(nodes.map((n) => n.id))));
    edgeChanges.add(getSelectionChanges(this.systemEdgeLookup));
    this.triggerNodesChange(nodeChanges);
    this.triggerEdgesChange(edgeChanges);
  };

  addSelectedEdges = (edges: Array<{ id: string }>) => {
    const edgeChanges = new EdgeChangeset<EdgeType>();
    if (this.multiSelectionActive) {
      for (const edge of edges) edgeChanges.add(selectionChange(edge.id, true));
      this.triggerEdgesChange(edgeChanges);
      return;
    }
    const nodeChanges = new NodeChangeset<NodeType>();
    nodeChanges.add(getSelectionChanges(this.systemNodeLookup, new Set()));
    edgeChanges.add(getSelectionChanges(this.systemEdgeLookup, new Set(edges.map((e) => e.id))));
    this.triggerEdgesChange(edgeChanges);
    this.triggerNodesChange(nodeChanges);
  };

  removeSelectedNodes = (nodes?: Array<{ id: string; selected?: boolean }>) => {
    const changes = new NodeChangeset<NodeType>();
    for (const node of nodes ?? this.nodes) {
      if (node.selected) changes.add(selectionChange(node.id, false));
    }
    this.triggerNodesChange(changes);
  };

  removeSelectedEdges = (edges?: Array<{ id: string; selected?: boolean }>) => {
    const changes = new EdgeChangeset<EdgeType>();
    for (const edge of edges ?? this.edges) {
      if (edge.selected) changes.add(selectionChange(edge.id, false));
    }
    this.triggerEdgesChange(changes);
  };

  /** Clears the selection; keeps it while `elementsSelectable` is off (xyflow/react #5217). */
  resetSelectedElements = () => {
    if (!this.elementsSelectable) return;
    this.removeSelectedNodes();
    this.removeSelectedEdges();
  };

  /** Click / Enter / Escape on a node (port of @xyflow/vue utils/node.ts handleNodeClick). */
  handleNodeClick(id: string, unselect = false, nodeElement?: HTMLElement | null) {
    const node = this.systemNodeLookup.get(id);
    if (!node) return;
    this.nodesSelectionActive = false;
    if (!node.selected) {
      this.addSelectedNodes([node]);
    } else if (unselect || this.multiSelectionActive) {
      this.removeSelectedNodes([node]);
      queueMicrotask(() => nodeElement?.blur());
    }
  }

  // ============================================================================================
  // Positions
  // ============================================================================================

  /** Drag results (and keyboard moves) become position changes; `changed` carries new positions. */
  updateNodePositions = (dragItems: Iterable<NodeDragItem | InternalNode<NodeType>>, changed = true, dragging = false) => {
    const changes = new NodeChangeset<NodeType>();
    const parentExpandChildren: { id: string; parentId: string; rect: Rect }[] = [];

    for (const item of dragItems) {
      const lookupNode = this.systemNodeLookup.get(item.id);
      const expandParentId = lookupNode?.expandParent ? lookupNode.parentId : undefined;
      const change: PositionChange = {
        id: item.id,
        type: 'position',
        dragging,
        positionAbsolute: item.internals.positionAbsolute,
      };

      if (changed) {
        change.position = item.position;
        if (expandParentId) {
          change.position = { x: Math.max(0, item.position.x), y: Math.max(0, item.position.y) };
          parentExpandChildren.push({
            id: item.id,
            parentId: expandParentId,
            rect: {
              ...item.internals.positionAbsolute,
              width: item.measured?.width ?? 0,
              height: item.measured?.height ?? 0,
            },
          });
        }
      }
      changes.add(change);
    }

    if (parentExpandChildren.length > 0) {
      changes.add(
        handleExpandParent(parentExpandChildren, this.systemNodeLookup, this.systemParentLookup, this.nodeOrigin) as never,
      );
    }

    this.triggerNodesChange(changes);
  };

  /** Arrow-key move of the selected nodes: 5px (20 with shift), or one grid cell when snapping. */
  moveSelectedNodes = (direction: XYPosition, isShiftPressed = false): Map<string, NodeDragItem> => {
    const xVelo = this.snapToGrid ? this.snapGrid[0] : 5;
    const yVelo = this.snapToGrid ? this.snapGrid[1] : 5;
    const factor = isShiftPressed ? 4 : 1;
    const dx = direction.x * xVelo * factor;
    const dy = direction.y * yVelo * factor;

    const updates = new Map<string, NodeDragItem>();
    for (const node of this.getSelectedNodes()) {
      if (!(node.draggable || (this.nodesDraggable && typeof node.draggable === 'undefined'))) continue;
      const internal = this.systemNodeLookup.get(node.id);
      if (!internal) continue;

      let nextPosition = {
        x: internal.internals.positionAbsolute.x + dx,
        y: internal.internals.positionAbsolute.y + dy,
      };
      if (this.snapToGrid) nextPosition = snapPosition(nextPosition, this.snapGrid);

      const { position, positionAbsolute } = calculateNodePosition({
        nodeId: node.id,
        nextPosition,
        nodeLookup: this.systemNodeLookup,
        nodeExtent: this.nodeExtent,
        nodeOrigin: this.nodeOrigin,
      });

      updates.set(node.id, {
        id: node.id,
        position,
        distance: { x: direction.x, y: direction.y },
        measured: getNodeDimensions(internal),
        internals: { positionAbsolute },
      });
    }

    this.updateNodePositions(updates.values(), true, false);
    return updates;
  };

  // ============================================================================================
  // Removing
  // ============================================================================================

  deleteElements = async ({
    nodes = [],
    edges = [],
  }: {
    nodes?: Array<Partial<NodeType> & { id: string }>;
    edges?: Array<Partial<EdgeType> & { id: string }>;
  }) => {
    const { nodes: matchingNodes, edges: matchingEdges } = await getElementsToRemove<NodeType, EdgeType>({
      nodesToRemove: nodes,
      edgesToRemove: edges,
      nodes: this.nodes,
      edges: this.edges,
      onBeforeDelete: this.onBeforeDelete as never,
    });

    if (matchingEdges.length) {
      this.emit('onEdgesDelete', matchingEdges);
      const changes = new EdgeChangeset<EdgeType>();
      for (const edge of matchingEdges) changes.add(removeChange(edge.id));
      this.triggerEdgesChange(changes);
    }
    if (matchingNodes.length) {
      this.emit('onNodesDelete', matchingNodes);
      const changes = new NodeChangeset<NodeType>();
      for (const node of matchingNodes) changes.add(removeChange(node.id));
      this.triggerNodesChange(changes);
    }
    if (matchingNodes.length || matchingEdges.length) {
      this.emit('onDelete', { nodes: matchingNodes, edges: matchingEdges });
    }

    return { deletedNodes: matchingNodes, deletedEdges: matchingEdges };
  };

  // ============================================================================================
  // Geometry helpers (React Flow's useReactFlow surface)
  // ============================================================================================

  getNodesBounds = (nodes: Array<NodeType | InternalNode<NodeType> | string>) =>
    getNodesBoundsSystem(nodes as never, { nodeLookup: this.systemNodeLookup as never, nodeOrigin: this.nodeOrigin });

  /** Port of React Flow's useReactFlow `getNodeRect`. */
  #getNodeRect(node: NodeType | { id: string }): Rect | null {
    const nodeToUse = (isNodeBase(node) ? node : this.systemNodeLookup.get(node.id)) as NodeType | undefined;
    if (!nodeToUse) return null;
    const position = nodeToUse.parentId
      ? evaluateAbsolutePosition(
          nodeToUse.position,
          nodeToUse.measured,
          nodeToUse.parentId,
          this.systemNodeLookup,
          this.nodeOrigin,
        )
      : nodeToUse.position;
    const nodeWithPosition = {
      ...nodeToUse,
      position,
      width: nodeToUse.measured?.width ?? nodeToUse.width,
      height: nodeToUse.measured?.height ?? nodeToUse.height,
    };
    return nodeToRect(nodeWithPosition, nodeToUse.parentId ? undefined : this.nodeOrigin);
  }

  /**
   * Partial: the two nodes/areas intersect partially. A node contained in the other (or the other
   * way round) counts as fully intersecting.
   */
  getIntersectingNodes = (nodeOrRect: NodeType | { id: string } | Rect, partially = true, nodes?: NodeType[]) => {
    const isRect = isRectObject(nodeOrRect);
    const nodeRect = isRect ? (nodeOrRect as Rect) : this.#getNodeRect(nodeOrRect as { id: string });
    const hasNodesOption = nodes !== undefined;
    if (!nodeRect) return [];

    return (nodes || this.nodes).filter((n) => {
      const internalNode = this.systemNodeLookup.get(n.id);
      if (
        internalNode &&
        !isRect &&
        (n.id === (nodeOrRect as { id: string }).id || !internalNode.internals.positionAbsolute)
      ) {
        return false;
      }
      const currNodeRect = nodeToRect(hasNodesOption ? n : internalNode!, this.nodeOrigin);
      const overlappingArea = getOverlappingArea(currNodeRect, nodeRect);
      const partiallyVisible = partially && overlappingArea > 0;
      return (
        partiallyVisible ||
        overlappingArea >= currNodeRect.width * currNodeRect.height ||
        overlappingArea >= nodeRect.width * nodeRect.height
      );
    });
  };

  isNodeIntersecting = (nodeOrRect: NodeType | { id: string } | Rect, area: Rect, partially = true) => {
    const isRect = isRectObject(nodeOrRect);
    const nodeRect = isRect ? (nodeOrRect as Rect) : this.#getNodeRect(nodeOrRect as { id: string });
    if (!nodeRect) return false;
    const overlappingArea = getOverlappingArea(nodeRect, area);
    const partiallyVisible = partially && overlappingArea > 0;
    return (
      partiallyVisible ||
      overlappingArea >= area.width * area.height ||
      overlappingArea >= nodeRect.width * nodeRect.height
    );
  };

  // ============================================================================================
  // Errors and events
  // ============================================================================================

  /**
   * `@onError(code, message)` with React Flow's codes ('003', '015', ...); without it, a warning in
   * development. https://reactflow.dev/error lists the codes.
   */
  emitError(code: ErrorCode, message: string) {
    const onError = this.callbacks['onError'];
    if (onError) {
      onError(code, message);
    } else if (import.meta.env?.DEV) {
      console.warn(`[Ember Flow]: ${message} Help: https://reactflow.dev/error#${code}`);
    }
  }

  #reported = new Set<string>();
  /**
   * For errors found while rendering (an unknown node type, a missing handle): reported once per
   * message, after the render, since `@onError` may write tracked state.
   */
  reportError(code: ErrorCode, message: string) {
    const key = `${code}:${message}`;
    if (this.#reported.has(key)) return;
    this.#reported.add(key);
    queueMicrotask(() => this.emitError(code, message));
  }

  emit(name: string, ...args: unknown[]) {
    return this.callbacks[name]?.(...args);
  }

  destroy() {
    clearTimeout(this.#commitTimer);
    this.panZoom?.destroy();
    for (const tracker of Object.values(this.keys)) tracker.destroy();
  }
}

// `errorMessages` is re-exported for apps that want system's wording
export { errorMessages };


/** Port of React Flow's utils/changes.ts `getElementsDiffChanges`. */
function getElementsDiffChanges(items: Array<{ id: string }>, lookup: Map<string, any>): unknown[] {
  const changes: unknown[] = [];
  const itemsLookup = new Map(items.map((item) => [item.id, item]));
  for (const item of items) {
    const lookupItem = lookup.get(item.id);
    const storeItem = lookupItem?.internals?.userNode ?? lookupItem;
    if (storeItem !== undefined && storeItem !== item) {
      changes.push(replaceChange({ ...item }));
    }
    if (storeItem === undefined) {
      changes.push(addChange({ ...item }));
    }
  }
  for (const [id] of lookup) {
    if (itemsLookup.get(id) === undefined) changes.push(removeChange(id));
  }
  return changes;
}

function stableIds<T extends { id: string }>(items: T[], prev: string[], save: (ids: string[]) => void) {
  if (prev.length === items.length) {
    let same = true;
    for (let i = 0; i < items.length; i++) {
      if (items[i]!.id !== prev[i]) {
        same = false;
        break;
      }
    }
    if (same) return prev;
  }
  const ids = items.map((item) => item.id);
  save(ids);
  return ids;
}

function sameEntries<K, V>(a: Map<K, V>, b: Map<K, V>) {
  if (a.size !== b.size) return false;
  for (const [key, value] of a) {
    if (b.get(key) !== value) return false;
  }
  return true;
}

