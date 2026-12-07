// Ember Flow public API. Everything is imported from 'ember-xyflow' (plus 'ember-xyflow/style.css').
import './context.ts';

export { default as EmberFlow } from './components/ember-flow.gts';
export { default as EmberFlowProvider } from './components/ember-flow-provider.gts';
export { default as FlowContext } from './components/flow-context.gts';
export { default as Handle } from './components/handle.gts';
export {
  BaseEdge,
  BezierEdge,
  EdgeLabelRenderer,
  EdgeText,
  SimpleBezierEdge,
  StraightEdge,
  StepEdge,
  SmoothStepEdge,
} from './edges/index.ts';
export { getSimpleBezierPath } from './utils/simple-bezier.ts';
export { setupEmberFlow } from './context.ts';
export { FlowStore } from './store/flow-store.ts';
export {
  useConnection,
  useEdge,
  useEdgeId,
  useEdges,
  useEmberFlow,
  useHandleConnections,
  useInternalNode,
  useKeyPress,
  useNode,
  useNodeConnections,
  useNodeId,
  useNodes,
  useNodesData,
  useNodesInitialized,
  useOnSelectionChange,
  useOnViewportChange,
  useStore,
  useUpdateNodeInternals,
  useViewport,
  type Box,
} from './hooks.ts';

export type * from './types.ts';
export type { EmberFlowSignature } from './components/ember-flow.gts';
export type { EmberFlowProviderSignature } from './components/ember-flow-provider.gts';
export type { FlowContextSignature } from './components/flow-context.gts';

// Re-exported from @xyflow/system, as React Flow and Vue Flow do.
export {
  addEdge,
  applyEdgeChanges,
  applyNodeChanges,
  ConnectionLineType,
  ConnectionMode,
  EdgeChangeset,
  getBezierPath,
  getConnectedEdges,
  getIncomers,
  getNodesBounds,
  getOutgoers,
  getSmoothStepPath,
  getStraightPath,
  getViewportForBounds,
  MarkerType,
  NodeChangeset,
  PanOnScrollMode,
  Position,
  reconnectEdge,
  SelectionMode,
} from '@xyflow/system';
export type {
  ColorMode,
  Connection,
  ConnectionState,
  FinalConnectionState,
  HandleType,
  NodeConnection,
  Viewport,
  XYPosition,
  Rect,
  NodeChange,
  EdgeChange,
} from '@xyflow/system';
export * from './plugins/index.ts';
export { ResizeControlVariant, type ControlPosition, type ResizeParams, type ShouldResize } from '@xyflow/system';
