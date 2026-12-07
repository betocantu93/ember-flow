import { modifier } from 'ember-modifier';
import type { FlowStore } from '../store/flow-store.ts';

/** Hands the flow's root element to the store (used by measurement and screen <-> flow math). */
export default modifier<{ Element: HTMLDivElement; Args: { Positional: [store: FlowStore] } }>((element, [store]) => {
  store.domNode = element;
  return () => {
    if (store.domNode === element) store.domNode = null;
  };
});
