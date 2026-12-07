import Component from '@glimmer/component';
import { registerDestructor } from '@ember/destroyable';
import NodeWrapper from './node-wrapper.gts';
import type { FlowStore } from '../store/flow-store.ts';

interface Signature {
  Args: { store: FlowStore };
}

/** One ResizeObserver per flow; measurement updates are batched into one store call per frame. */
export default class NodeRenderer extends Component<Signature> {
  resizeObserver: ResizeObserver | null =
    typeof ResizeObserver === 'undefined'
      ? null
      : new ResizeObserver((entries) => {
          const updates = new Map();
          for (const entry of entries) {
            const id = entry.target.getAttribute('data-id');
            if (id) updates.set(id, { id, nodeElement: entry.target as HTMLDivElement, force: true });
          }
          this.args.store.updateNodeInternals(updates);
        });

  constructor(owner: unknown, args: Signature['Args']) {
    super(owner as never, args);
    registerDestructor(this, () => this.resizeObserver?.disconnect());
  }

  <template>
    <div class="ember-flow__nodes ember-flow__container">
      {{#each @store.visibleNodeIds key="@identity" as |id|}}
        <NodeWrapper @id={{id}} @store={{@store}} @resizeObserver={{this.resizeObserver}} />
      {{/each}}
    </div>
  </template>
}
