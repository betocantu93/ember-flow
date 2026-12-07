import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import {
  errorMessages,
  areConnectionMapsEqual,
  ConnectionMode,
  getConnectedEdges,
  handleConnectionChange,
  isMouseEvent,
  nodeHasDimensions,
  Position,
  type HandleType,
  type InternalNodeUpdate,
  type IsValidConnection,
  type NodeConnection,
} from '@xyflow/system';
import { consumeNodeId, consumeStore } from '../context.ts';
import type { Edge, InternalNode } from '../types.ts';
import { classNames } from '../utils/style.ts';

export type HandleConnectable =
  | boolean
  | 'single'
  | number
  | ((node: InternalNode, connectedEdges: Edge[]) => boolean);

export interface HandleSignature {
  Element: HTMLDivElement;
  Args: {
    type?: HandleType;
    position?: Position;
    id?: string | null;
    isConnectable?: HandleConnectable;
    isConnectableStart?: boolean;
    isConnectableEnd?: boolean;
    isValidConnection?: IsValidConnection;
    /** Edges touching this handle were added. */
    onConnect?: (connections: NodeConnection[]) => void;
    /** Edges touching this handle were removed. */
    onDisconnect?: (connections: NodeConnection[]) => void;
  };
  Blocks: { default: [] };
}

const lookupKey = (nodeId: string, type: HandleType, handleId: string | null) =>
  `${nodeId}-${type}${handleId ? `-${handleId}` : ''}`;

/** A connection point on a node (port of @xyflow/vue's Handle). Reads the node id from context. */
export default class Handle extends Component<HandleSignature> {
  store = consumeStore(this);
  nodeId = consumeNodeId(this) ?? '';

  constructor(owner: unknown, args: HandleSignature['Args']) {
    super(owner as never, args);
    if (!this.nodeId) this.store.reportError('010', errorMessages['error010']());
  }

  @cached
  get type(): HandleType {
    return this.args.type ?? 'source';
  }

  @cached
  get position(): Position {
    return this.args.position ?? Position.Top;
  }

  @cached
  get handleId(): string | null {
    return this.args.id ?? null;
  }

  @cached
  get isConnectableStart() {
    return this.args.isConnectableStart ?? true;
  }

  @cached
  get isConnectableEnd() {
    return this.args.isConnectableEnd ?? true;
  }

  @cached
  get internalNode() {
    return this.store.nodeLookup.get(this.nodeId);
  }

  #connectedHere(edges: Edge[]) {
    const { type, nodeId, handleId } = this;
    return edges.filter((edge) => {
      if (edge[type] !== nodeId) return false;
      const id = edge[`${type}Handle`];
      return id ? id === handleId : true;
    });
  }

  @cached
  get isHandleConnectable(): boolean {
    const connectable = this.args.isConnectable;
    if (connectable === undefined || typeof connectable === 'boolean') {
      return connectable ?? this.store.nodesConnectable;
    }
    const node = this.internalNode;
    const connectedEdges = node ? getConnectedEdges([node], this.store.edges) : [];
    if (connectable === 'single') return this.#connectedHere(connectedEdges).length === 0;
    if (typeof connectable === 'number') return this.#connectedHere(connectedEdges).length < connectable;
    return node ? connectable(node as InternalNode, connectedEdges) : false;
  }

  @cached
  get ariaLabel() {
    return this.store.ariaLabelConfig['handle.ariaLabel'];
  }

  #isSelf(handle: { nodeId: string; id?: string | null; type: HandleType } | null | undefined) {
    return Boolean(handle) && handle!.nodeId === this.nodeId && (handle!.id ?? null) === this.handleId && handle!.type === this.type;
  }

  @cached
  get className() {
    const { store } = this;
    const connection = store.connection;
    const fromHandle = connection.inProgress ? connection.fromHandle : null;
    const toHandle = connection.inProgress ? connection.toHandle : null;
    const clickFrom = store.connectionClickStartHandle;
    const connectable = this.isHandleConnectable;
    const connectionInProcess = fromHandle !== null;
    const isPossibleEndHandle =
      store.connectionMode === ConnectionMode.Strict
        ? fromHandle?.type !== this.type
        : this.nodeId !== fromHandle?.nodeId || this.handleId !== (fromHandle?.id ?? null);
    const connectingTo = this.#isSelf(toHandle);

    return classNames(
      'ember-flow__handle',
      `ember-flow__handle-${this.position}`,
      this.handleId && `ember-flow__handle-${this.handleId}`,
      store.noDragClassName,
      store.noPanClassName,
      this.type,
      {
        connectable,
        connecting: this.#isSelf(clickFrom),
        connectablestart: this.isConnectableStart,
        connectableend: this.isConnectableEnd,
        connectingfrom: this.#isSelf(fromHandle),
        connectingto: connectingTo,
        valid: connectingTo && connection.isValid === true,
        connectionindicator:
          connectable &&
          (!connectionInProcess || isPossibleEndHandle) &&
          (connectionInProcess || clickFrom ? this.isConnectableEnd : this.isConnectableStart),
      },
    );
  }

  onPointerDown = (event: MouseEvent | TouchEvent) => {
    const isMouse = isMouseEvent(event);
    if (!this.isHandleConnectable || !this.isConnectableStart) return;
    if (isMouse && event.button !== 0) return;
    this.store.startConnection(event, {
      nodeId: this.nodeId,
      handleId: this.handleId,
      type: this.type,
      isValidConnection: this.args.isValidConnection,
    });
  };

  onClick = (event: MouseEvent) => {
    if (!this.nodeId || (!this.store.connectionClickStartHandle && !this.isConnectableStart)) return;
    if (!this.isHandleConnectable) return;
    this.store.clickConnect(event, {
      nodeId: this.nodeId,
      handleId: this.handleId,
      type: this.type,
      isValidConnection: this.args.isValidConnection,
    });
  };

  /**
   * A handle mounted after its node was measured isn't in the node's handle bounds yet: re-measure
   * the node. Fresh nodes measure all their handles together, so this is a no-op for them.
   */
  measureOnInsert = modifier((element: HTMLDivElement) => {
    const node = this.internalNode;
    const bounds = node?.internals.handleBounds?.[this.type];
    if (!node || !nodeHasDimensions(node) || bounds?.some((b) => (b.id ?? null) === this.handleId)) return;
    const frame = requestAnimationFrame(() => {
      const nodeElement = element.closest<HTMLDivElement>('.ember-flow__node');
      if (!nodeElement) return;
      const updates = new Map<string, InternalNodeUpdate>([[this.nodeId, { id: this.nodeId, nodeElement, force: true }]]);
      this.store.updateNodeInternals(updates);
    });
    return () => cancelAnimationFrame(frame);
  });

  #prevConnections: Map<string, NodeConnection> | null = null;

  /** Fires `@onConnect` / `@onDisconnect` after edges touching this handle change (post-render). */
  watchConnections = modifier((_element: HTMLDivElement, [onConnect, onDisconnect]: [
    HandleSignature['Args']['onConnect'],
    HandleSignature['Args']['onDisconnect'],
  ]) => {
    if (!onConnect && !onDisconnect) return;
    void this.store.connectionRev;
    const connections = this.store.connectionLookup.get(lookupKey(this.nodeId, this.type, this.handleId));
    const prev = this.#prevConnections;
    if (prev && !areConnectionMapsEqual(connections, prev)) {
      const next = connections ?? new Map<string, NodeConnection>();
      handleConnectionChange(prev, next, onDisconnect);
      handleConnectionChange(next, prev, onConnect);
    }
    this.#prevConnections = new Map(connections);
  });

  <template>
    <div
      data-id="{{this.store.id}}-{{this.nodeId}}-{{this.handleId}}-{{this.type}}"
      data-handleid={{this.handleId}}
      data-nodeid={{this.nodeId}}
      data-handlepos={{this.position}}
      aria-label={{this.ariaLabel}}
      class={{this.className}}
      {{on "mousedown" this.onPointerDown}}
      {{on "touchstart" this.onPointerDown passive=true}}
      {{on "click" this.onClick}}
      {{this.measureOnInsert}}
      {{this.watchConnections @onConnect @onDisconnect}}
      ...attributes
    >
      {{yield}}
    </div>
  </template>
}
