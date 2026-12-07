import Modifier from 'ember-modifier';
import type { FlowStore } from '../store/flow-store.ts';

interface Signature {
  Args: { Positional: [store: FlowStore] };
}

/**
 * Fires `@onInit` once the viewport is ready, and `@onNodesInitialized` each time the nodes become
 * measured (port of @xyflow/vue's useOnInitHandler and NodeRenderer's watcher). A modifier runs
 * after render, so the callbacks may update tracked state.
 */
export default class InitEventsModifier extends Modifier<Signature> {
  #initFired = false;
  #nodesWereInitialized = false;

  modify(_element: Element, [store]: [FlowStore]) {
    const viewportReady = store.viewportInitialized;
    const nodesInitialized = store.nodesInitialized;

    if (viewportReady && !this.#initFired) {
      this.#initFired = true;
      store.emit('onInit', store);
    }

    if (nodesInitialized && !this.#nodesWereInitialized) {
      store.emit('onNodesInitialized', store.getNodes());
    }
    this.#nodesWereInitialized = nodesInitialized;
  }
}
