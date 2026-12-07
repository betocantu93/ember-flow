import Modifier from 'ember-modifier';
import type { FlowStore } from '../store/flow-store.ts';
import type { EmberFlowOptions } from '../types.ts';

interface Signature {
  Args: { Positional: [store: FlowStore, options: EmberFlowOptions] };
}

/**
 * Args -> store, after render (the equivalent of React's StoreUpdater / Vue's useWatchProps). The
 * store constructor applied the first set; this applies later changes, writing only what changed.
 */
export default class SyncStoreModifier extends Modifier<Signature> {
  #prev: EmberFlowOptions | null = null;

  modify(_element: Element, [store, options]: [FlowStore, EmberFlowOptions]) {
    if (this.#prev === null) {
      // the store was constructed from these very options
      this.#prev = options;
      return;
    }
    if (this.#prev !== options) {
      store.applyOptions(options, this.#prev);
      this.#prev = options;
    }
  }
}
