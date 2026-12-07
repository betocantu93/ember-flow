import type {
  ConnectionLineType,
  HandleBounds,
  XYPosition,
  EdgeMarkerType,
  ConnectionMode,
  CoordinateExtent,
  DefaultEdgeOptionsBase,
  EdgeBase,
  FitViewOptionsBase,
  InternalNodeBase,
  NodeBase,
  NodeChangeset,
  NodeOrigin,
  EdgeChangeset,
  OnConnect,
  PanOnScrollMode,
  Position,
  SelectionMode,
  SnapGrid,
  Viewport,
  ZIndexMode,
  AriaLabelConfig,
  IsValidConnection,
  OnError,
  PanZoomInstance,
  OnBeforeDeleteBase,
  Connection,
  FinalConnectionState,
  HandleType,
  OnConnectStartParams,
} from '@xyflow/system';
import type { ComponentLike } from '@glint/template';
import type { FlowStore } from './store/flow-store.ts';

export type Styles = Record<string, string | number | undefined | null>;
export type ClassValue = string | undefined | null;

/**
 * Everything Ember Flow needs to know about a node. To update a node, create a new node object.
 */
export type Node<
  NodeData extends Record<string, unknown> = Record<string, unknown>,
  NodeType extends string | undefined = string | undefined,
> = NodeBase<NodeData, NodeType> & {
  /** Additional class names applied to the node element. */
  class?: ClassValue;
  /** Additional inline styles applied to the node element. */
  style?: Styles;
  /** Whether the node can be focused for keyboard interaction (a11y). */
  focusable?: boolean;
  /** The ARIA role of the node element. */
  ariaRole?: string;
  /** Escape hatch for adding custom attributes to the node element. */
  domAttributes?: Record<string, string | number | boolean | undefined>;
};

export type InternalNode<NodeType extends Node = Node> = InternalNodeBase<NodeType>;

export type Edge<
  EdgeData extends Record<string, unknown> = Record<string, unknown>,
  EdgeType extends string | undefined = string | undefined,
> = EdgeBase<EdgeData, EdgeType> & {
  label?: string;
  labelStyle?: Styles;
  labelShowBg?: boolean;
  labelBgStyle?: Styles;
  labelBgPadding?: [number, number];
  labelBgBorderRadius?: number;
  class?: ClassValue;
  style?: Styles;
  focusable?: boolean;
  reconnectable?: boolean | 'source' | 'target';
  pathOptions?: Record<string, unknown>;
  domAttributes?: Record<string, string | number | boolean | undefined>;
};

export type DefaultEdgeOptions = DefaultEdgeOptionsBase<Edge>;
export type FitViewOptions<NodeType extends Node = Node> = FitViewOptionsBase<NodeType>;

/** Args every custom node component receives. */
export interface NodeProps<NodeType extends Node = Node> {
  id: string;
  data: NodeType['data'];
  type: NodeType['type'];
  selected: boolean;
  dragging: boolean;
  draggable: boolean;
  selectable: boolean;
  deletable: boolean;
  isConnectable: boolean;
  zIndex: number;
  positionAbsoluteX: number;
  positionAbsoluteY: number;
  width?: number;
  height?: number;
  parentId?: string;
  sourcePosition?: Position;
  targetPosition?: Position;
  dragHandle?: string;
}

/** Args a custom `connectionLineComponent` receives (React Flow's ConnectionLineComponentProps). */
export interface ConnectionLineComponentProps<NodeType extends Node = Node> {
  fromX: number;
  fromY: number;
  fromPosition: Position;
  toX: number;
  toY: number;
  toPosition: Position;
  fromNode: InternalNode<NodeType>;
  fromHandle: HandleBounds | null;
  toNode: InternalNode<NodeType> | null;
  toHandle: HandleBounds | null;
  markerStart?: string;
  markerEnd?: string;
  connectionStatus: string | null;
  connectionLineType: ConnectionLineType;
  connectionLineStyle?: Styles;
  pointer: XYPosition;
}

/** Args every custom edge component receives. */
export interface EdgeProps<EdgeType extends Edge = Edge> {
  id: string;
  source: string;
  target: string;
  type?: string;
  data?: EdgeType['data'];
  selected?: boolean;
  animated?: boolean;
  selectable?: boolean;
  deletable?: boolean;
  reconnectable?: boolean | 'source' | 'target';
  label?: string;
  labelStyle?: Styles;
  labelShowBg?: boolean;
  labelBgStyle?: Styles;
  labelBgPadding?: [number, number];
  labelBgBorderRadius?: number;
  style?: Styles;
  markerStart?: string;
  markerEnd?: string;
  sourceX: number;
  sourceY: number;
  targetX: number;
  targetY: number;
  sourcePosition: Position;
  targetPosition: Position;
  sourceHandleId?: string | null;
  targetHandleId?: string | null;
  interactionWidth?: number;
  pathOptions?: Record<string, unknown>;
}

export type NodeComponent<NodeType extends Node = Node> = ComponentLike<{ Args: NodeProps<NodeType> }>;
export type EdgeComponent<EdgeType extends Edge = Edge> = ComponentLike<{ Args: EdgeProps<EdgeType> }>;
export type NodeTypes = Record<string, NodeComponent<any>>;
export type EdgeTypes = Record<string, EdgeComponent<any>>;

export type KeyCode = string | string[] | null | boolean;

export type ViewportEvent = { event: MouseEvent | TouchEvent | null; viewport: Viewport };

/**
 * Every option `<EmberFlow>` accepts, as args or inside `@options`. Names and defaults follow React Flow.
 */
export interface EmberFlowOptions<NodeType extends Node = Node, EdgeType extends Edge = Edge> {
  id?: string;
  nodes?: NodeType[];
  edges?: EdgeType[];
  nodeTypes?: NodeTypes;
  edgeTypes?: EdgeTypes;
  defaultViewport?: Partial<Viewport>;
  viewport?: Viewport;
  minZoom?: number;
  maxZoom?: number;
  translateExtent?: CoordinateExtent;
  nodeExtent?: CoordinateExtent;
  nodeOrigin?: NodeOrigin;
  fitView?: boolean;
  fitViewOptions?: FitViewOptions<NodeType>;
  forceColorMode?: 'light' | 'dark';
  selectionMode?: SelectionMode;
  preventScrolling?: boolean;
  zoomOnScroll?: boolean;
  zoomOnPinch?: boolean;
  zoomOnDoubleClick?: boolean;
  panOnScroll?: boolean;
  panOnScrollSpeed?: number;
  panOnScrollMode?: PanOnScrollMode;
  panOnDrag?: boolean | number[];
  paneDragThreshold?: number;
  selectionOnDrag?: boolean;
  onlyRenderVisibleElements?: boolean;
  nodesDraggable?: boolean;
  nodesConnectable?: boolean;
  nodesFocusable?: boolean;
  edgesFocusable?: boolean;
  edgesReconnectable?: boolean;
  elementsSelectable?: boolean;
  selectNodesOnDrag?: boolean;
  nodeDragThreshold?: number;
  snapToGrid?: boolean;
  snapGrid?: SnapGrid;
  connectionMode?: ConnectionMode;
  connectionLineType?: ConnectionLineType;
  connectionLineStyle?: Styles;
  /** Vue Flow's connection line options; `markerStart`/`markerEnd` get marker definitions. */
  connectionLineOptions?: {
    type?: ConnectionLineType;
    style?: Styles;
    class?: string;
    markerStart?: EdgeMarkerType;
    markerEnd?: EdgeMarkerType;
  };
  /** Color of edge markers that don't set one. */
  defaultMarkerColor?: string;
  connectionRadius?: number;
  connectOnClick?: boolean;
  /** Pixels the pointer must move before a drag from a handle starts a connection. */
  connectionDragThreshold?: number;
  /** Custom connection line, rendered inside the connection line's `<g>`. */
  connectionLineComponent?: ComponentLike<{ Args: ConnectionLineComponentProps }>;
  isValidConnection?: IsValidConnection<EdgeType>;
  defaultEdgeOptions?: DefaultEdgeOptions;
  elevateNodesOnSelect?: boolean;
  elevateEdgesOnSelect?: boolean;
  zIndexMode?: ZIndexMode;
  noDragClassName?: string;
  noWheelClassName?: string;
  noPanClassName?: string;
  deleteKeyCode?: KeyCode;
  selectionKeyCode?: KeyCode;
  multiSelectionKeyCode?: KeyCode;
  panActivationKeyCode?: KeyCode;
  zoomActivationKeyCode?: KeyCode;
  autoPanOnConnect?: boolean;
  autoPanOnNodeDrag?: boolean;
  autoPanOnNodeFocus?: boolean;
  autoPanOnSelection?: boolean;
  autoPanSpeed?: number;
  disableKeyboardA11y?: boolean;
  ariaLabelConfig?: Partial<AriaLabelConfig>;
  reconnectRadius?: number;
  onBeforeDelete?: OnBeforeDeleteBase<NodeType, EdgeType>;

  // events: Vue Flow's payload shapes (one object argument), React Flow's callback names
  onNodesChange?: (changes: NodeChangeset<NodeType>) => void;
  onEdgesChange?: (changes: EdgeChangeset<EdgeType>) => void;
  /** Managed mode: the new array after the store applied its own changes. */
  onNodesUpdate?: (nodes: NodeType[]) => void;
  onEdgesUpdate?: (edges: EdgeType[]) => void;
  onConnect?: OnConnect;
  onError?: OnError;
  /** Once the viewport is ready; receives the flow instance. */
  onInit?: (instance: FlowStore<NodeType, EdgeType>) => void;
  onNodesInitialized?: (nodes: NodeType[]) => void;

  onMoveStart?: (event: ViewportEvent) => void;
  onMove?: (event: ViewportEvent) => void;
  onMoveEnd?: (event: ViewportEvent) => void;
  onViewportChangeStart?: (viewport: Viewport) => void;
  onViewportChange?: (viewport: Viewport) => void;
  onViewportChangeEnd?: (viewport: Viewport) => void;

  onPaneClick?: (event: MouseEvent) => void;
  onPaneContextMenu?: (event: MouseEvent) => void;
  onPaneScroll?: (event: WheelEvent) => void;
  onPaneMouseEnter?: (event: PointerEvent) => void;
  onPaneMouseMove?: (event: PointerEvent) => void;
  onPaneMouseLeave?: (event: PointerEvent) => void;

  onNodeClick?: (event: NodeMouseEvent<NodeType>) => void;
  onNodeDoubleClick?: (event: NodeMouseEvent<NodeType>) => void;
  onNodeContextMenu?: (event: NodeMouseEvent<NodeType>) => void;
  onNodeMouseEnter?: (event: NodeMouseEvent<NodeType>) => void;
  onNodeMouseMove?: (event: NodeMouseEvent<NodeType>) => void;
  onNodeMouseLeave?: (event: NodeMouseEvent<NodeType>) => void;
  onNodeDragStart?: (event: NodeDragEvent<NodeType>) => void;
  onNodeDrag?: (event: NodeDragEvent<NodeType>) => void;
  onNodeDragStop?: (event: NodeDragEvent<NodeType>) => void;

  onSelectionStart?: (event: PointerEvent) => void;
  onSelectionEnd?: (event: PointerEvent) => void;
  onSelectionChange?: (params: { nodes: NodeType[]; edges: EdgeType[] }) => void;
  onSelectionDragStart?: (event: NodeDragEvent<NodeType>) => void;
  onSelectionDrag?: (event: NodeDragEvent<NodeType>) => void;
  onSelectionDragStop?: (event: NodeDragEvent<NodeType>) => void;
  onSelectionContextMenu?: (event: { event: MouseEvent; nodes: NodeType[] }) => void;

  onNodesDelete?: (nodes: NodeType[]) => void;
  onEdgesDelete?: (edges: EdgeType[]) => void;
  onDelete?: (params: { nodes: NodeType[]; edges: EdgeType[] }) => void;

  onEdgeClick?: (event: EdgeMouseEvent<EdgeType>) => void;
  onEdgeDoubleClick?: (event: EdgeMouseEvent<EdgeType>) => void;
  onEdgeContextMenu?: (event: EdgeMouseEvent<EdgeType>) => void;
  onEdgeMouseEnter?: (event: EdgeMouseEvent<EdgeType>) => void;
  onEdgeMouseMove?: (event: EdgeMouseEvent<EdgeType>) => void;
  onEdgeMouseLeave?: (event: EdgeMouseEvent<EdgeType>) => void;

  onConnectStart?: (params: { event?: MouseEvent | TouchEvent } & OnConnectStartParams) => void;
  onConnectEnd?: (params: { event?: MouseEvent | TouchEvent; connectionState: FinalConnectionState }) => void;
  onClickConnectStart?: (params: { event?: MouseEvent | TouchEvent } & OnConnectStartParams) => void;
  onClickConnectEnd?: (params: { event?: MouseEvent | TouchEvent; connectionState: FinalConnectionState }) => void;
  onReconnect?: (params: { event: MouseEvent | TouchEvent; edge: EdgeType; connection: Connection }) => void;
  onReconnectStart?: (params: { event: MouseEvent | TouchEvent; edge: EdgeType; handleType: HandleType }) => void;
  onReconnectEnd?: (params: {
    event: MouseEvent | TouchEvent;
    edge: EdgeType;
    handleType: HandleType;
    connectionState: FinalConnectionState;
  }) => void;
}

export type { PanZoomInstance };

export interface NodeMouseEvent<NodeType extends Node = Node> {
  event: MouseEvent;
  node: NodeType;
}

export interface NodeDragEvent<NodeType extends Node = Node> {
  event: MouseEvent | TouchEvent;
  node: NodeType;
  nodes: NodeType[];
}

export interface EdgeMouseEvent<EdgeType extends Edge = Edge> {
  event: MouseEvent;
  edge: EdgeType;
}
