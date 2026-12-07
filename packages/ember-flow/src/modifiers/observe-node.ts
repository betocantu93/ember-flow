import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type { FlowStore } from '../store/flow-store.ts';
import type { InternalNode } from '../types.ts';

interface Signature {
  Element: HTMLDivElement;
  Args: {
    Positional: [store: FlowStore, resizeObserver: ResizeObserver | null, node: InternalNode];
  };
}

/**
 * Observes a node element for measurement. When the node's type or handle positions change, its
 * internals (handle bounds) are re-measured immediately. While the node is not initialized (a
 * controlled update dropped its `measured` or handle bounds) it is observed afresh, so the
 * ResizeObserver reports it again even though its size did not change (React's useNodeObserver).
 */
export class NodeObserver {
  #element: HTMLDivElement | null = null;
  #observer: ResizeObserver | null = null;
  #key: string | null = null;

  destroy() {
    if (this.#element) this.#observer?.unobserve(this.#element);
  }

  update(element: HTMLDivElement, store: FlowStore, resizeObserver: ResizeObserver | null, node: InternalNode) {
    // internal nodes are replaced on every change, so the node itself is the only argument
    const { id, type, sourcePosition, targetPosition } = node;
    const initialized = Boolean(node.measured.width && node.measured.height && node.internals.handleBounds);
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

export default class ObserveNodeModifier extends Modifier<Signature> {
  #observer = new NodeObserver();

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => this.#observer.destroy());
  }

  modify(element: HTMLDivElement, [store, resizeObserver, node]: Signature['Args']['Positional']) {
    this.#observer.update(element, store, resizeObserver, node);
  }
}
