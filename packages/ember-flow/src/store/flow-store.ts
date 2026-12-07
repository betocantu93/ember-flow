import { tracked, cached } from '@glimmer/tracking';
import { trackedMap } from '@ember/reactive/collections';
import {
  adoptUserNodes,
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
  PanOnScrollMode,
  pointToRendererPoint,
  rendererPointToPoint,
  SelectionMode,
  updateConnectionLookup,
  updateNodeInternals as updateNodeInternalsSystem,
  withResolvers,
  type AriaLabelConfig,
  type ConnectionLookup,
  type ConnectionState,
  type CoordinateExtent,
  type EdgeLookup,
  type InternalNodeUpdate,
  type NodeLookup,
  type NodeOrigin,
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
import { KeyPressTracker } from '../utils/key-press.ts';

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
  'connectionRadius',
  'connectOnClick',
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
  'colorMode',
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
  @tracked transform: Transform = [0, 0, 1];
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
  @tracked multiSelectionActive = false;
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
  @tracked connectionRadius = 20;
  @tracked connectOnClick = true;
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
  @tracked colorMode: EmberFlowOptions['colorMode'] = undefined;
  @tracked forceColorMode: EmberFlowOptions['forceColorMode'] = undefined;
  @tracked onBeforeDelete: EmberFlowOptions<NodeType, EdgeType>['onBeforeDelete'] = undefined;
  @tracked ariaLabelConfig: AriaLabelConfig = defaultAriaLabelConfig;
  @tracked defaultViewport: Viewport = { x: 0, y: 0, zoom: 1 };

  /** Callback args (`onNodesChange`, `onMove`, ...). Not tracked: they are only called, never rendered. */
  callbacks: Record<string, Callback | undefined> = {};
  /** Whether nodes/edges are controlled (`@nodes` + `@onNodesChange`) or managed by the store. */
  nodesControlled = false;
  edgesControlled = false;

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
        this.emitError('error016' as ErrorCode, `Node is invalid (id: ${(node as { id?: string })?.id ?? `index ${i}`})`);
        continue;
      }
      if (seen.has(node.id)) {
        this.emitError('error015' as ErrorCode, `Duplicate node id "${node.id}"`);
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

    if (this.#fitViewQueued && this.nodesInitialized) {
      void this.#resolveFitView();
    }
  }

  commitEdges(edges: EdgeType[]) {
    const seen = new Set<string>();
    const valid: EdgeType[] = [];
    for (const edge of edges) {
      if (!isEdgeBase(edge)) {
        this.emitError('error016' as ErrorCode, `Edge is invalid`);
        continue;
      }
      if (seen.has(edge.id)) {
        this.emitError('error015' as ErrorCode, `Duplicate edge id "${edge.id}"`);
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
      return;
    }
    onEdgesChange?.(changes);
    const next = changes.applyTo(this.edges);
    this.commitEdges(next);
    this.callbacks['onEdgesUpdate']?.(next);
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

  /** All visible nodes are measured and have handle bounds. */
  get nodesInitialized(): boolean {
    const lookup = this.nodeLookup;
    if (lookup.size === 0) return false;
    for (const node of lookup.values()) {
      if (!node.hidden && (node.internals.handleBounds === undefined || !node.measured?.width || !node.measured?.height)) {
        return false;
      }
    }
    return true;
  }

  get viewportInitialized(): boolean {
    return Boolean(this.panZoom && this.width && this.height);
  }

  getNode(id: string): NodeType | undefined {
    return this.nodeLookup.get(id)?.internals.userNode;
  }

  getInternalNode(id: string): InternalNode<NodeType> | undefined {
    return this.nodeLookup.get(id);
  }

  getEdge(id: string): EdgeType | undefined {
    return this.edgeLookup.get(id);
  }

  getNodes(): NodeType[] {
    return this.nodes;
  }

  getEdges(): EdgeType[] {
    return this.edges;
  }

  // ============================================================================================
  // Instance actions (subset for M1; the rest lands with the milestones that need them)
  // ============================================================================================

  setNodes = (nodes: NodeType[] | ((nodes: NodeType[]) => NodeType[])) => {
    this.commitNodes(typeof nodes === 'function' ? nodes(this.nodes) : nodes);
  };

  setEdges = (edges: EdgeType[] | ((edges: EdgeType[]) => EdgeType[])) => {
    this.commitEdges(typeof edges === 'function' ? edges(this.edges) : edges);
  };

  panBy = (delta: XYPosition) =>
    panBySystem({
      delta,
      panZoom: this.panZoom,
      transform: this.transform,
      translateExtent: this.translateExtent,
      width: this.width,
      height: this.height,
    });

  zoomIn = async (options?: ViewportHelperFunctionOptions) => (this.panZoom ? this.panZoom.scaleBy(1.2, options) : false);

  zoomOut = async (options?: ViewportHelperFunctionOptions) =>
    this.panZoom ? this.panZoom.scaleBy(1 / 1.2, options) : false;

  zoomTo = async (zoomLevel: number, options?: ViewportHelperFunctionOptions) =>
    this.panZoom ? this.panZoom.scaleTo(zoomLevel, options) : false;

  getZoom = () => this.transform[2];

  setViewport = async (viewport: Partial<Viewport>, options?: ViewportHelperFunctionOptions) => {
    if (!this.panZoom) return false;
    const [x, y, zoom] = this.transform;
    return this.panZoom.setViewport({ x: viewport.x ?? x, y: viewport.y ?? y, zoom: viewport.zoom ?? zoom }, options);
  };

  getViewport = (): Viewport => this.viewport;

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
      this.transform,
      options.snapToGrid ?? this.snapToGrid,
      this.snapGrid,
    );
  };

  flowToScreenPosition = (position: XYPosition): XYPosition => {
    if (!this.domNode) return position;
    const { x: domX, y: domY } = this.domNode.getBoundingClientRect();
    const rendererPosition = rendererPointToPoint(position, this.transform);
    return { x: rendererPosition.x + domX, y: rendererPosition.y + domY };
  };

  toObject = () => ({
    nodes: this.nodes.map((node) => ({ ...node })),
    edges: this.edges.map((edge) => ({ ...edge })),
    viewport: this.viewport,
  });

  // ============================================================================================
  // Errors and events
  // ============================================================================================

  emitError(code: ErrorCode, message: string) {
    const onError = this.callbacks['onError'];
    if (onError) {
      onError(code, message);
    } else if (import.meta.env?.DEV) {
      console.warn(`[Ember Flow]: ${message} Help: https://reactflow.dev/error#${code.replace('error', '')}`);
    }
  }

  emit(name: string, ...args: unknown[]) {
    return this.callbacks[name]?.(...args);
  }

  destroy() {
    this.panZoom?.destroy();
    for (const tracker of Object.values(this.keys)) tracker.destroy();
  }
}

// `errorMessages` is re-exported for apps that want system's wording
export { errorMessages };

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

