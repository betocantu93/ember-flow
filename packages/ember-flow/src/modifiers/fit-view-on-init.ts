import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type { FlowStore } from '../store/flow-store.ts';

interface Signature {
  Args: { Positional: [store: FlowStore] };
}

/**
 * Drives the `fitView` arg's initial fit (port of @xyflow/vue's useFitViewOnInit): fit once nodes are
 * measured and the pane has a size, re-fit while the container is still settling, stop after a frame
 * of stable size or as soon as the user pans or zooms.
 */
export default class FitViewOnInitModifier extends Modifier<Signature> {
  #done = false;
  #frame: number | undefined;

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => this.#frame !== undefined && cancelAnimationFrame(this.#frame));
  }

  modify(_element: Element, [store]: [FlowStore]) {
    // consume everything that should re-trigger a fit
    const ready = store.fitViewOnInit && store.panZoom && store.nodesInitialized && store.width && store.height;
    if (this.#done || store.userMovedViewport || !ready) return;

    void store.fitView(store.fitViewOptions);
    store.fitViewOnInitDone = true;

    if (this.#frame !== undefined) cancelAnimationFrame(this.#frame);
    this.#frame = requestAnimationFrame(() => {
      this.#done = true;
    });
  }
}
