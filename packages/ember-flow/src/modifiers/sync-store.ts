import { modifier } from 'ember-modifier';
import type { FlowStore } from '../store/flow-store.ts';
import type { EmberFlowOptions } from '../types.ts';

/**
 * Args -> store, after render (the equivalent of React's StoreUpdater / Vue's useWatchProps). The
 * store remembers what it applied last, so this writes only what changed, and nothing when the
 * store already pulled these args itself (controlled changes, see `FlowStore#pullOptions`).
 */
export default modifier<{ Args: { Positional: [store: FlowStore, options: EmberFlowOptions] } }>(
  (_element, [store, options]) => {
    store.syncOptions(options);
  },
);
