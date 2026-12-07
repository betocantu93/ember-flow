import type { XYPosition } from '@xyflow/system';

export const ARIA_NODE_DESC_KEY = 'ember-flow__node-desc';
export const ARIA_EDGE_DESC_KEY = 'ember-flow__edge-desc';
export const ARIA_LIVE_MESSAGE = 'ember-flow__aria-live';

export const elementSelectionKeys = ['Enter', ' ', 'Escape'];

export const arrowKeyDiffs: Record<string, XYPosition> = {
  ArrowUp: { x: 0, y: -1 },
  ArrowDown: { x: 0, y: 1 },
  ArrowLeft: { x: -1, y: 0 },
  ArrowRight: { x: 1, y: 0 },
};
