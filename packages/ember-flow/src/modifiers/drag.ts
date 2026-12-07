import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import {
  infiniteExtent,
  isCoordinateExtent,
  XYDrag,
  type NodeBase,
  type NodeDragItem,
  type XYDragInstance,
} from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';
import type { Node } from '../types.ts';

export interface DragEventArgs {
  event: MouseEvent | TouchEvent;
  node: Node;
  nodes: Node[];
}

interface Signature {
  Element: HTMLElement;
  Args: {
    Positional: [store: FlowStore];
    Named: {
      /** The dragged node; omitted for the multi-node selection rectangle. */
      nodeId?: string;
      disabled?: boolean;
      selectable?: boolean;
      dragHandle?: string;
      onDragStart?: (args: DragEventArgs) => void;
      onDrag?: (args: DragEventArgs) => void;
      onDragStop?: (args: DragEventArgs) => void;
      onDraggingChange?: (dragging: boolean) => void;
      /** All of the above as one object (one reference for the template to revalidate). */
      options?: Omit<Signature['Args']['Named'], 'options'>;
    };
  };
}

export type DragNamed = Signature['Args']['Named'];
type Named = DragNamed;

/**
 * Port of @xyflow/vue's `useDrag`: one XYDrag per draggable element. Position updates from the
 * pointer handler and from XYDrag's auto-pan loop are coalesced into one commit per frame.
 * Used by the `Drag` modifier below and directly by the node element modifier.
 */
export class DragController {
  #instance: XYDragInstance | null = null;
  #element: HTMLElement | null = null;
  #store: FlowStore | null = null;
  #named: Named = {};

  #pendingItems: NodeDragItem[] | null = null;
  #pendingDragging = false;
  #pendingFrame = 0;

  destroy() {
    this.#teardown();
  }

  update(element: HTMLElement, store: FlowStore, named: Named) {
    this.#element = element;
    this.#store = store;
    this.#named = named;

    // read (and so track) everything `update` depends on
    const disabled = Boolean(named.disabled);
    const options = {
      noDragClassName: store.noDragClassName,
      handleSelector: named.dragHandle,
      isSelectable: named.selectable,
      nodeId: named.nodeId,
      domNode: element as Element,
    };

    if (disabled) {
      this.#teardown();
      return;
    }

    if (!this.#instance) {
      this.#instance = this.#create(store);
    }
    this.#instance.update(options);
  }

  #flushPending = () => {
    if (this.#pendingFrame) {
      cancelAnimationFrame(this.#pendingFrame);
      this.#pendingFrame = 0;
    }
    const items = this.#pendingItems;
    if (!items || !this.#store) return;
    this.#pendingItems = null;
    this.#store.updateNodePositions(items, true, this.#pendingDragging);
  };

  #teardown() {
    this.#flushPending();
    this.#instance?.destroy();
    this.#instance = null;
  }

  #create(store: FlowStore): XYDragInstance {
    return XYDrag({
      getStoreItems: () => ({
        nodes: store.nodes as NodeBase[],
        nodeLookup: store.systemNodeLookup as never,
        edges: store.edges,
        nodeExtent: isCoordinateExtent(store.nodeExtent) ? store.nodeExtent : infiniteExtent,
        snapGrid: store.snapGrid,
        snapToGrid: store.snapToGrid,
        nodeOrigin: store.nodeOrigin,
        multiSelectionActive: store.multiSelectionActive,
        domNode: store.domNode,
        transform: store.liveTransform,
        autoPanOnNodeDrag: store.autoPanOnNodeDrag,
        nodesDraggable: store.nodesDraggable,
        selectNodesOnDrag: store.selectNodesOnDrag,
        nodeDragThreshold: store.nodeDragThreshold,
        panBy: store.panBy,
        onError: (code, message) => store.emitError(code, message),
        unselectNodesAndEdges: (params) => {
          store.removeSelectedNodes(params?.nodes);
          store.removeSelectedEdges(params?.edges);
        },
        updateNodePositions: (dragItems, isDragging) => {
          const items: NodeDragItem[] = [];
          for (const item of dragItems.values()) {
            const node = store.systemNodeLookup.get(item.id);
            items.push({
              id: item.id,
              position: item.position,
              distance: 'distance' in item ? (item as NodeDragItem).distance : { x: 0, y: 0 },
              measured: {
                width: item.measured?.width ?? node?.measured.width ?? 0,
                height: item.measured?.height ?? node?.measured.height ?? 0,
              },
              internals: {
                positionAbsolute: item.internals?.positionAbsolute ??
                  node?.internals.positionAbsolute ?? { x: 0, y: 0 },
              },
              extent: item.extent,
              parentId: item.parentId,
              expandParent: item.expandParent,
              dragging: item.dragging,
              origin: item.origin,
            });
          }
          this.#pendingItems = items;
          this.#pendingDragging = isDragging ?? false;
          if (!this.#pendingFrame) {
            this.#pendingFrame = requestAnimationFrame(this.#flushPending);
          }
        },
        autoPanSpeed: store.autoPanSpeed,
      }),
      onNodeMouseDown: (nodeId) => {
        store.handleNodeClick(nodeId, false, this.#element);
      },
      onDragStart: (event, _items, node, nodes) => {
        this.#named.onDraggingChange?.(true);
        this.#named.onDragStart?.({ event, node: node as Node, nodes: nodes as Node[] });
      },
      onDrag: (event, _items, node, nodes) => {
        this.#named.onDrag?.({ event, node: node as Node, nodes: nodes as Node[] });
      },
      onDragStop: (event, _items, node, nodes) => {
        this.#flushPending();
        this.#named.onDraggingChange?.(false);
        this.#named.onDragStop?.({ event, node: node as Node, nodes: nodes as Node[] });
      },
    });
  }
}

export default class DragModifier extends Modifier<Signature> {
  #controller = new DragController();

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => this.#controller.destroy());
  }

  modify(element: HTMLElement, [store]: [FlowStore], args: Named) {
    this.#controller.update(element, store, args.options ?? args);
  }
}
