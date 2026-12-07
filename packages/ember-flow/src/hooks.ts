/**
 * Hooks (DESIGN.md 2.3): plain functions that take the calling component (or any object rendered
 * under a flow) as first argument. Context is read lazily, so they work in field initializers.
 *
 * ```ts
 * class MyNode extends Component<{ Args: NodeProps }> {
 *   flow = useEmberFlow(this);
 *   connections = useNodeConnections(this, { handleType: 'target' });
 * }
 * ```
 */
import { cached } from '@glimmer/tracking';
import { registerDestructor } from '@ember/destroyable';
import {
  areConnectionMapsEqual,
  getConnectionsFromLookup,
  handleConnectionChange,
  shallowNodeData,
  type HandleType,
  type InternalNodeUpdate,
  type NodeConnection,
  type Viewport,
} from '@xyflow/system';
import { consumeEdgeId, consumeNodeId, consumeStore } from './context.ts';
import type { FlowStore } from './store/flow-store.ts';
import type { Edge, InternalNode, KeyCode, Node } from './types.ts';
import { KeyPressTracker } from './utils/key-press.ts';
import { trackedValues } from './utils/tracked.ts';

export interface Box<T> {
  readonly current: T;
}

/** A `{ current }` box over a getter: store it in a field once, read `.current` in templates. */
class GetterBox<T> implements Box<T> {
  #get: () => T;
  constructor(get: () => T) {
    this.#get = get;
  }
  get current(): T {
    return this.#get();
  }
}

/** Like GetterBox, but the value is memoized against everything it read. */
class CachedBox<T> implements Box<T> {
  #get: () => T;
  constructor(get: () => T) {
    this.#get = get;
  }
  @cached
  get current(): T {
    return this.#get();
  }
}

/** The flow instance: `getNodes`, `setNodes`, `fitView`, `screenToFlowPosition`, ... */
export function useEmberFlow<NodeType extends Node = Node, EdgeType extends Edge = Edge>(
  context: object,
): FlowStore<NodeType, EdgeType> {
  return consumeStore(context) as unknown as FlowStore<NodeType, EdgeType>;
}

/** The store itself. Read fields in getters/templates; autotracking is the selector. */
export function useStore<NodeType extends Node = Node, EdgeType extends Edge = Edge>(
  context: object,
): FlowStore<NodeType, EdgeType> {
  return useEmberFlow<NodeType, EdgeType>(context);
}

/** The id of the node this component is rendered in, if any. */
export function useNodeId(context: object): string | undefined {
  return consumeNodeId(context);
}

/** The id of the edge this component is rendered in, if any. */
export function useEdgeId(context: object): string | undefined {
  return consumeEdgeId(context);
}

export function useNodes<NodeType extends Node = Node>(context: object): Box<NodeType[]> {
  const store = useEmberFlow<NodeType>(context);
  return new GetterBox(() => store.nodes);
}

export function useEdges<EdgeType extends Edge = Edge>(context: object): Box<EdgeType[]> {
  const store = useEmberFlow<Node, EdgeType>(context);
  return new GetterBox(() => store.edges);
}

export function useViewport(context: object): Box<Viewport> {
  const store = useEmberFlow(context);
  // a tracked reader of the viewport: while one exists, pan and zoom gestures render every frame
  // instead of taking the fast path (see FlowStore#setTransform)
  store.trackedViewportReaders++;
  registerDestructor(context, () => store.trackedViewportReaders--);
  return new GetterBox(() => store.viewport);
}

/** One node by id (defaults to the surrounding node). Per-id: other nodes changing don't invalidate it. */
export function useNode<NodeType extends Node = Node>(context: object, id?: string): Box<NodeType | undefined> {
  const store = useEmberFlow<NodeType>(context);
  const nodeId = id ?? consumeNodeId(context);
  return new GetterBox(() => (nodeId ? store.getNode(nodeId) : undefined));
}

export function useInternalNode<NodeType extends Node = Node>(
  context: object,
  id?: string,
): Box<InternalNode<NodeType> | undefined> {
  const store = useEmberFlow<NodeType>(context);
  const nodeId = id ?? consumeNodeId(context);
  return new GetterBox(() => (nodeId ? store.getInternalNode(nodeId) : undefined));
}

export function useEdge<EdgeType extends Edge = Edge>(context: object, id?: string): Box<EdgeType | undefined> {
  const store = useEmberFlow<Node, EdgeType>(context);
  const edgeId = id ?? consumeEdgeId(context);
  return new GetterBox(() => (edgeId ? store.getEdge(edgeId) : undefined));
}

type NodeData<NodeType extends Node> = Pick<NodeType, 'id' | 'data' | 'type'>;

/**
 * `{ id, type, data }` of the given node(s). Identity is stable while those nodes' data is
 * unchanged (`shallowNodeData`), so dependents don't re-render when unrelated nodes move.
 */
export function useNodesData<NodeType extends Node = Node>(
  context: object,
  nodeIds: string | undefined | (() => string | undefined),
): Box<NodeData<NodeType> | null>;
export function useNodesData<NodeType extends Node = Node>(
  context: object,
  nodeIds: string[] | (() => string[]),
): Box<NodeData<NodeType>[]>;
/**
 * Pass a function for ids that change (React re-runs its hook each render; an Ember field
 * initializer runs once): `useNodesData(this, () => this.connections.current[0]?.source)`.
 * No id gives `null`.
 */
export function useNodesData<NodeType extends Node = Node>(
  context: object,
  ids: string | string[] | undefined | (() => string | string[] | undefined),
): Box<any> {
  const store = useEmberFlow<NodeType>(context);
  let prev: NodeData<NodeType> | NodeData<NodeType>[] | null = null;
  return new CachedBox(() => {
    const nodeIds = typeof ids === 'function' ? ids() : ids;
    let next: NodeData<NodeType> | NodeData<NodeType>[] | null;
    if (Array.isArray(nodeIds)) {
      next = [];
      for (const id of nodeIds) {
        const node = store.nodeLookup.get(id);
        if (node) next.push({ id: node.id, type: node.type, data: node.data } as NodeData<NodeType>);
      }
    } else {
      const node = nodeIds === undefined ? undefined : store.nodeLookup.get(nodeIds);
      next = node ? ({ id: node.id, type: node.type, data: node.data } as NodeData<NodeType>) : null;
    }
    if (prev !== null && shallowNodeData(prev as never, next as never)) return prev;
    prev = next;
    return next;
  });
}

/** The connection in progress (`inProgress`, `from`, `to`, `isValid`, ...). */
export function useConnection(context: object) {
  const store = useEmberFlow(context);
  return new GetterBox(() => store.connection);
}

export function useNodesInitialized(context: object, options: { includeHiddenNodes?: boolean } = {}): Box<boolean> {
  const store = useEmberFlow(context);
  return new GetterBox(() => {
    const lookup = store.nodeLookup;
    if (lookup.size === 0) return false;
    for (const node of trackedValues(lookup)) {
      if (!options.includeHiddenNodes && node.hidden) continue;
      if (node.internals.handleBounds === undefined || !node.measured?.width || !node.measured?.height) return false;
    }
    return true;
  });
}

/** Re-measures nodes (and their handles) after their content changed outside of Ember Flow's view. */
export function useUpdateNodeInternals(context: object): (ids?: string | string[]) => void {
  const store = useEmberFlow(context);
  return (ids) => {
    const nodeId = consumeNodeId(context);
    const list = ids === undefined ? (nodeId ? [nodeId] : []) : Array.isArray(ids) ? ids : [ids];
    const updates = new Map<string, InternalNodeUpdate>();
    for (const id of list) {
      const nodeElement = store.domNode?.querySelector<HTMLDivElement>(
        `.ember-flow__node[data-id="${CSS.escape(id)}"]`,
      );
      if (nodeElement) updates.set(id, { id, nodeElement, force: true });
    }
    requestAnimationFrame(() => store.updateNodeInternals(updates));
  };
}

/** Whether a key (or combination) is pressed; torn down with `context`. */
export function useKeyPress(
  context: object,
  keyCode: KeyCode,
  options: { target?: EventTarget; actInsideInputWithModifier?: boolean; preventDefault?: boolean } = {},
): Box<boolean> {
  const tracker = new KeyPressTracker(keyCode, options, options.target);
  registerDestructor(context, () => tracker.destroy());
  return new GetterBox(() => tracker.pressed);
}

export interface UseNodeConnectionsOptions {
  /** Node id; defaults to the surrounding node. */
  id?: string;
  handleType?: HandleType;
  handleId?: string;
  onConnect?: (connections: NodeConnection[]) => void;
  onDisconnect?: (connections: NodeConnection[]) => void;
}

/** The connections of a node (optionally one handle). `onConnect`/`onDisconnect` fire on changes. */
export function useNodeConnections(context: object, options: UseNodeConnectionsOptions = {}): Box<NodeConnection[]> {
  const store = useEmberFlow(context);
  const nodeId = options.id ?? consumeNodeId(context);
  let prevConnections: Map<string, NodeConnection> | null = null;

  const lookupKey = () =>
    `${nodeId}${options.handleType ? (options.handleId ? `-${options.handleType}-${options.handleId}` : `-${options.handleType}`) : ''}`;

  const box = new CachedBox(() => {
    // tracked: bumped whenever connectionLookup changes
    void store.connectionRev;
    const connections = store.connectionLookup.get(lookupKey());
    if (options.onConnect || options.onDisconnect) {
      // fire after this computation: the callbacks may write tracked state
      const current = connections;
      queueMicrotask(() => {
        const next = current ?? new Map<string, NodeConnection>();
        if (!areConnectionMapsEqual(next, prevConnections ?? undefined)) {
          const prev = prevConnections ?? new Map<string, NodeConnection>();
          handleConnectionChange(prev, next, options.onDisconnect);
          handleConnectionChange(next, prev, options.onConnect);
          prevConnections = next;
        }
      });
    }
    return nodeId
      ? getConnectionsFromLookup(store.connectionLookup, {
          nodeId,
          type: options.handleType,
          handleId: options.handleId,
        })
      : [];
  });
  return box;
}

/** @deprecated use `useNodeConnections` */
export function useHandleConnections(
  context: object,
  options: { type: HandleType; id?: string; nodeId?: string; onConnect?: UseNodeConnectionsOptions['onConnect']; onDisconnect?: UseNodeConnectionsOptions['onDisconnect'] },
): Box<NodeConnection[]> {
  return useNodeConnections(context, {
    id: options.nodeId,
    handleType: options.type,
    handleId: options.id,
    onConnect: options.onConnect,
    onDisconnect: options.onDisconnect,
  });
}

/** Subscribe to viewport changes for the lifetime of `context`. */
export function useOnViewportChange(
  context: object,
  handlers: {
    onStart?: (viewport: Viewport) => void;
    onChange?: (viewport: Viewport) => void;
    onEnd?: (viewport: Viewport) => void;
  },
): void {
  const store = useEmberFlow(context);
  const unsubscribe = store.subscribe('viewport', handlers);
  registerDestructor(context, unsubscribe);
}

/** Subscribe to selection changes for the lifetime of `context`. */
export function useOnSelectionChange<NodeType extends Node = Node, EdgeType extends Edge = Edge>(
  context: object,
  handlers: { onChange: (params: { nodes: NodeType[]; edges: EdgeType[] }) => void },
): void {
  const store = useEmberFlow<NodeType, EdgeType>(context);
  const unsubscribe = store.subscribe('selection', handlers as never);
  registerDestructor(context, unsubscribe);
}
