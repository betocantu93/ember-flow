import Component from '@glimmer/component';
import type { FlowStore } from '../store/flow-store.ts';
import { styleString } from '../utils/style.ts';

interface Signature {
  Args: { store: FlowStore };
  Blocks: { default: [] };
}

/** The transformed layer: everything in it pans and zooms. */
export default class Viewport extends Component<Signature> {
  get style() {
    const { store } = this.args;
    const [x, y, zoom] = store.transform;
    const hidden = store.fitViewOnInit && !store.fitViewOnInitDone;
    return styleString({ transform: `translate(${x}px, ${y}px) scale(${zoom})`, opacity: hidden ? 0 : undefined });
  }

  <template>
    <div class="ember-flow__viewport xyflow__viewport ember-flow__container" style={{this.style}}>
      {{yield}}
    </div>
  </template>
}
