import Component from '@glimmer/component';
import type { FlowStore } from '../store/flow-store.ts';
import type { Transform } from '@xyflow/system';
import liveTransform from '../modifiers/live-transform.ts';
import { styleString } from '../utils/style.ts';

export const viewportTransform = ([x, y, zoom]: Transform) => `translate(${x}px, ${y}px) scale(${zoom})`;
const applyTransform = (element: Element, transform: Transform) => {
  (element as HTMLElement).style.transform = viewportTransform(transform);
};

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
    return styleString({ transform: viewportTransform([x, y, zoom]), opacity: hidden ? 0 : undefined });
  }

  <template>
    <div
      class="ember-flow__viewport xyflow__viewport ember-flow__container"
      style={{this.style}}
      {{liveTransform @store applyTransform}}
    >
      {{yield}}
    </div>
  </template>
}
