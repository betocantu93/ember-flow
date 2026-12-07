import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import type { Styles } from '../types.ts';
import { styleString } from '../utils/style.ts';

export interface EdgeTextSignature {
  Element: Element;
  Args: {
    x?: number;
    y?: number;
    label?: string;
    labelStyle?: Styles;
    labelShowBg?: boolean;
    labelBgStyle?: Styles;
    labelBgPadding?: [number, number];
    labelBgBorderRadius?: number;
  };
  Blocks: { default: [] };
}

/**
 * An edge label: text centred on (x, y) over an optional background rect. The text box is measured
 * after render (getBBox) and again once fonts settle; moving the label does not re-measure.
 */
export default class EdgeText extends Component<EdgeTextSignature> {
  @tracked width = 0;
  @tracked height = 0;

  get padding(): [number, number] {
    return this.args.labelBgPadding ?? [2, 4];
  }

  get radius() {
    return this.args.labelBgBorderRadius ?? 2;
  }

  get showBg() {
    return this.args.labelShowBg ?? true;
  }

  get transform() {
    return `translate(${(this.args.x ?? 0) - this.width / 2} ${(this.args.y ?? 0) - this.height / 2})`;
  }

  get bgWidth() {
    return `${this.width + 2 * this.padding[0]}px`;
  }

  get bgHeight() {
    return `${this.height + 2 * this.padding[1]}px`;
  }

  get bgX() {
    return -this.padding[0];
  }

  get bgY() {
    return -this.padding[1];
  }

  get textY() {
    return this.height / 2;
  }

  style = (s?: Styles) => (s ? styleString(s) : undefined);

  measure = modifier((element: Element, [_label]: [unknown]) => {
    const el = element as SVGTextElement;
    let alive = true;
    const read = () => {
      if (!alive || !el.isConnected) return;
      const box = el.getBBox();
      if (box.width !== this.width || box.height !== this.height) {
        this.width = box.width;
        this.height = box.height;
      }
    };
    // post-render: measuring writes tracked state, so never in the same render pass
    queueMicrotask(read);
    requestAnimationFrame(read);
    void document.fonts?.ready?.then(read);
    return () => (alive = false);
  });

  <template>
    <g
      transform={{this.transform}}
      visibility={{if this.width "visible" "hidden"}}
      class="ember-flow__edge-textwrapper"
    >
      {{#if this.showBg}}
        <rect
          class="ember-flow__edge-textbg"
          width={{this.bgWidth}}
          height={{this.bgHeight}}
          x={{this.bgX}}
          y={{this.bgY}}
          style={{this.style @labelBgStyle}}
          rx={{this.radius}}
          ry={{this.radius}}
        />
      {{/if}}
      <text
        class="ember-flow__edge-text"
        y={{this.textY}}
        dy="0.3em"
        style={{this.style @labelStyle}}
        {{this.measure @label}}
        ...attributes
      >{{#if (has-block)}}{{yield}}{{else}}{{@label}}{{/if}}</text>
    </g>
  </template>
}
