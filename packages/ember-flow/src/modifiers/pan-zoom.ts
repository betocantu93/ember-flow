import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import { isLeftClickPan, XYPanZoom, type PanZoomInstance } from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';

interface Signature {
  Element: HTMLDivElement;
  Args: { Positional: [store: FlowStore] };
}

/** Port of @xyflow/vue's ZoomPane setup: one XYPanZoom per flow, on `.ember-flow__renderer`. */
export default class PanZoomModifier extends Modifier<Signature> {
  #instance: PanZoomInstance | null = null;

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => this.#instance?.destroy());
  }

  modify(element: HTMLDivElement, [store]: [FlowStore]) {
    if (!this.#instance) {
      this.#install(element, store);
    }

    // Everything read below is tracked: the modifier re-runs when any of it changes.
    const panKeyPressed = store.keys.pan.pressed;
    const selectionKeyPressed = store.keys.selection.pressed;
    const shouldPanOnDrag = !selectionKeyPressed && (panKeyPressed || store.panOnDrag);
    const shouldPanOnScroll = panKeyPressed || store.panOnScroll;

    this.#instance!.update({
      zoomOnScroll: store.zoomOnScroll,
      zoomOnPinch: store.zoomOnPinch,
      panOnScroll: shouldPanOnScroll,
      panOnScrollSpeed: store.panOnScrollSpeed,
      panOnScrollMode: store.panOnScrollMode,
      zoomOnDoubleClick: store.zoomOnDoubleClick,
      panOnDrag: shouldPanOnDrag,
      panActivationKeyPressed: panKeyPressed,
      zoomActivationKeyPressed: store.keys.zoom.pressed,
      preventScrolling: store.preventScrolling,
      noPanClassName: store.noPanClassName,
      userSelectionActive: store.userSelectionActive,
      noWheelClassName: store.noWheelClassName,
      paneDragThreshold: store.paneDragThreshold,
      onPaneContextMenu: (event) => store.emit('onPaneContextMenu', event),
      onTransformChange: (transform) => {
        store.setTransform(transform);
        const viewport = { x: transform[0], y: transform[1], zoom: transform[2] };
        store.emit('onViewportChange', viewport);
        store.notifyViewport('change', viewport);
      },
      connectionInProgress: store.connection.inProgress,
      lib: 'ember',
    });
  }

  #install(element: HTMLDivElement, store: FlowStore) {
    const [x, y, zoom] = store.initialTransform;
    const instance = XYPanZoom({
      domNode: element,
      minZoom: store.minZoom,
      maxZoom: store.maxZoom,
      translateExtent: store.translateExtent,
      viewport: { x, y, zoom },
      onDraggingChange: (dragging) => {
        store.paneDragging = dragging;
      },
      onPanZoomStart: (event, viewport) => {
        store.beginViewportGesture();
        if (event) store.userMovedViewport = true;
        store.emit('onMoveStart', { event, viewport });
        store.emit('onViewportChangeStart', viewport);
        store.notifyViewport('start', viewport);
      },
      onPanZoom: (event, viewport) => {
        store.emit('onMove', { event, viewport });
      },
      onPanZoomEnd: (event, viewport) => {
        store.endViewportGesture();
        store.emit('onMoveEnd', { event, viewport });
        store.emit('onViewportChangeEnd', viewport);
        store.notifyViewport('end', viewport);
      },
    });
    this.#instance = instance;
    const initial = instance.getViewport();
    store.transform = [initial.x, initial.y, initial.zoom];
    store.panZoom = instance;
  }
}

export { isLeftClickPan };
