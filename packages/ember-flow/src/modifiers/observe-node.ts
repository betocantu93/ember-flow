import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type { FlowStore } from '../store/flow-store.ts';

interface Signature {
  Element: HTMLDivElement;
  Args: {
    Positional: [store: FlowStore, resizeObserver: ResizeObserver | null, id: string];
    Named: { type?: string; sourcePosition?: string; targetPosition?: string; initialized?: boolean };
  };
}

/**
 * Observes a node element for measurement. When the node's type or handle positions change, its
 * internals (handle bounds) are re-measured immediately. While the node is not initialized (a
 * controlled update dropped its `measured` or handle bounds) it is observed afresh, so the
 * ResizeObserver reports it again even though its size did not change (React's useNodeObserver).
 */
export default class ObserveNodeModifier extends Modifier<Signature> {
  #element: HTMLDivElement | null = null;
  #observer: ResizeObserver | null = null;
  #key: string | null = null;

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => {
      if (this.#element) this.#observer?.unobserve(this.#element);
    });
  }

  modify(
    element: HTMLDivElement,
    [store, resizeObserver, id]: Signature['Args']['Positional'],
    { type, sourcePosition, targetPosition, initialized }: Signature['Args']['Named'],
  ) {
    const key = `${type}|${sourcePosition}|${targetPosition}`;
    if (!this.#element) {
      this.#element = element;
      this.#observer = resizeObserver;
      resizeObserver?.observe(element);
    } else if (this.#key !== key) {
      store.updateNodeInternals(new Map([[id, { id, nodeElement: element, force: true }]]));
    } else if (initialized === false) {
      resizeObserver?.unobserve(element);
      resizeObserver?.observe(element);
    }
    this.#key = key;
  }
}
