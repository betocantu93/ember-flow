import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import { DragController, type DragNamed } from './drag.ts';
import { NodeObserver } from './observe-node.ts';
import { applyAttrs, type Attrs } from '../utils/attrs.ts';
import type { Listeners } from './listen.ts';
import type { FlowStore } from '../store/flow-store.ts';
import type { InternalNode } from '../types.ts';

/** What the node element modifier needs from its NodeWrapper. */
export interface NodeElementHost {
  args: { store: FlowStore; resizeObserver: ResizeObserver | null };
  node: InternalNode | undefined;
  elementAttrs: Attrs;
  dragOptions: DragNamed;
  listeners: Listeners;
}

interface Signature {
  Element: HTMLDivElement;
  Args: { Positional: [host: NodeElementHost] };
}

/**
 * Everything dynamic about a node element, in one modifier: its attributes (class, style with the
 * position, a11y), its listeners, dragging (XYDrag) and measuring (ResizeObserver).
 *
 * A node's template used to bind each attribute separately, and Glimmer revalidates every binding
 * of every node after any tracked change, so a thousand nodes cost tens of thousands of tag checks
 * per drag frame. As one modifier, a node is one tag over the tracked values read here, and only
 * the nodes whose values changed run `modify`.
 */
export default class NodeElementModifier extends Modifier<Signature> {
  #attrs: Attrs | null = null;
  #drag = new DragController();
  #observer = new NodeObserver();
  #element: HTMLDivElement | null = null;
  #listeners: Listeners | null = null;

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    registerDestructor(this, () => {
      this.#drag.destroy();
      this.#observer.destroy();
      if (this.#element && this.#listeners) {
        for (const [name, handler] of Object.entries(this.#listeners)) {
          this.#element.removeEventListener(name, handler as EventListener);
        }
      }
    });
  }

  modify(element: HTMLDivElement, [host]: [NodeElementHost]) {
    const node = host.node;
    if (!node) return;
    const { store, resizeObserver } = host.args;

    if (!this.#element) {
      this.#element = element;
      this.#listeners = host.listeners;
      for (const [name, handler] of Object.entries(host.listeners)) {
        element.addEventListener(name, handler as EventListener);
      }
    }

    this.#attrs = applyAttrs(element, this.#attrs, host.elementAttrs);
    this.#drag.update(element, store, host.dragOptions);
    this.#observer.update(element, store, resizeObserver, node);
  }
}
