import type {
  ColorMode,
  ConnectionLineType,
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
} from '@xyflow/system';
import type { ComponentLike } from '@glint/template';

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
  colorMode?: ColorMode;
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
  connectionRadius?: number;
  connectOnClick?: boolean;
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

  // events
  onNodesChange?: (changes: NodeChangeset<NodeType>) => void;
  onEdgesChange?: (changes: EdgeChangeset<EdgeType>) => void;
  onNodesUpdate?: (nodes: NodeType[]) => void;
  onEdgesUpdate?: (edges: EdgeType[]) => void;
  onConnect?: OnConnect;
  onError?: OnError;
  onInit?: (instance: unknown) => void;
  onMoveStart?: (event: ViewportEvent) => void;
  onMove?: (event: ViewportEvent) => void;
  onMoveEnd?: (event: ViewportEvent) => void;
  onViewportChange?: (viewport: Viewport) => void;
  onPaneClick?: (event: MouseEvent) => void;
  onPaneContextMenu?: (event: MouseEvent) => void;
  onNodesInitialized?: (nodes: NodeType[]) => void;
  onViewportChangeStart?: (viewport: Viewport) => void;
  onViewportChangeEnd?: (viewport: Viewport) => void;
  onNodeClick?: (event: { event: MouseEvent; node: NodeType }) => void;
  onNodeDragStart?: (...args: any[]) => void;
  onNodeDrag?: (...args: any[]) => void;
  onNodeDragStop?: (...args: any[]) => void;
  onEdgeClick?: (event: { event: MouseEvent; edge: EdgeType }) => void;
  onConnectStart?: (...args: any[]) => void;
  onConnectEnd?: (...args: any[]) => void;
  onClickConnectStart?: (...args: any[]) => void;
  onClickConnectEnd?: (...args: any[]) => void;
  onSelectionChange?: (...args: any[]) => void;
  onReconnect?: (...args: any[]) => void;
  onReconnectStart?: (...args: any[]) => void;
  onReconnectEnd?: (...args: any[]) => void;
}

export type { PanZoomInstance };
