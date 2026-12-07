import Component from '@glimmer/component';
import type { PanelPosition } from '@xyflow/system';
import { consumeStore } from '../context.ts';
import { classNames, styleString } from '../utils/style.ts';

export interface PanelSignature {
  Element: HTMLDivElement;
  Args: {
    /** Default `top-left`. */
    position?: PanelPosition;
    label?: string;
  };
  Blocks: { default: [] };
}

/** Content positioned over the flow (port of @xyflow/vue's Panel). Render it inside `<EmberFlow>`. */
export default class Panel extends Component<PanelSignature> {
  store = consumeStore(this);

  get className() {
    return classNames('ember-flow__panel', ...`${this.args.position ?? 'top-left'}`.split('-'));
  }

  get style() {
    return styleString({ pointerEvents: this.store.userSelectionActive ? 'none' : 'all' });
  }

  <template>
    <div class={{this.className}} aria-label={{@label}} style={{this.style}} ...attributes>
      {{yield}}
    </div>
  </template>
}
