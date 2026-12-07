import Component from '@glimmer/component';
import { consumeStore } from '../context.ts';
import { classNames, styleString } from '../utils/style.ts';
import type { Transform } from '@xyflow/system';
import liveTransform from '../modifiers/live-transform.ts';

export type BackgroundVariant = 'dots' | 'lines' | 'cross';

export const BackgroundVariant = {
  Dots: 'dots',
  Lines: 'lines',
  Cross: 'cross',
} as const satisfies Record<string, BackgroundVariant>;

export interface BackgroundSignature {
  Element: SVGSVGElement;
  Args: {
    /** Needed when a flow has more than one background. */
    id?: string;
    variant?: BackgroundVariant;
    /** Pattern gap, or `[x, y]`. Default 20. */
    gap?: number | [number, number];
    size?: number;
    lineWidth?: number;
    color?: string;
    bgColor?: string;
    patternClassName?: string;
    x?: number;
    y?: number;
    offset?: number | [number, number];
  };
  Blocks: { default: [patternId: string] };
}

const defaultSize: Record<BackgroundVariant, number> = { dots: 1, lines: 1, cross: 6 };

/** The dotted / lined / crossed grid behind the flow (port of @xyflow/vue's Background). */
export default class Background extends Component<BackgroundSignature> {
  store = consumeStore(this);

  get variant(): BackgroundVariant {
    return this.args.variant ?? 'dots';
  }

  get patternId() {
    return `pattern-${this.store.id}${this.args.id ?? ''}`;
  }

  get pattern() {
    return this.patternFor(this.store.transform);
  }

  patternFor([vx, vy, zoom]: Transform) {
    const { gap = 20, offset = 0, size } = this.args;
    const variant = this.variant;
    const patternSize = size || defaultSize[variant];
    const [gapX, gapY] = Array.isArray(gap) ? gap : [gap, gap];
    const scaledGap: [number, number] = [gapX * zoom || 1, gapY * zoom || 1];
    const scaledSize = patternSize * zoom;
    const [offsetX, offsetY] = Array.isArray(offset) ? offset : [offset, offset];
    const dimensions: [number, number] = variant === 'cross' ? [scaledSize, scaledSize] : scaledGap;
    const scaledOffset: [number, number] = [offsetX * zoom + dimensions[0] / 2, offsetY * zoom + dimensions[1] / 2];
    return {
      x: vx % scaledGap[0],
      y: vy % scaledGap[1],
      width: scaledGap[0],
      height: scaledGap[1],
      transform: `translate(-${scaledOffset[0]},-${scaledOffset[1]})`,
      radius: scaledSize / 2,
      linePath: `M${dimensions[0] / 2} 0 V${dimensions[1]} M0 ${dimensions[1] / 2} H${dimensions[0]}`,
    };
  }

  /** The fast path (see `live-transform`): the same attributes the template binds, set directly. */
  applyTransform = (svg: Element, transform: Transform) => {
    const pattern = svg.querySelector('pattern');
    if (!pattern) return;
    const p = this.patternFor(transform);
    pattern.setAttribute('x', String(p.x));
    pattern.setAttribute('y', String(p.y));
    pattern.setAttribute('width', String(p.width));
    pattern.setAttribute('height', String(p.height));
    pattern.setAttribute('patternTransform', p.transform);
    const shape = pattern.firstElementChild;
    if (shape?.tagName === 'circle') {
      shape.setAttribute('cx', String(p.radius));
      shape.setAttribute('cy', String(p.radius));
      shape.setAttribute('r', String(p.radius));
    } else if (shape) {
      shape.setAttribute('d', p.linePath);
    }
  };

  get style() {
    return styleString({
      '--xy-background-color-props': this.args.bgColor,
      '--xy-background-pattern-color-props': this.args.color,
    });
  }

  get fill() {
    return `url(#${this.patternId})`;
  }

  get isDots() {
    return this.variant === 'dots';
  }

  get patternClass() {
    return classNames('ember-flow__background-pattern', this.variant, this.args.patternClassName);
  }

  <template>
    <svg
      class="ember-flow__background ember-flow__container"
      style={{this.style}}
      ...attributes
      {{liveTransform this.store this.applyTransform}}
    >
      <pattern
        id={{this.patternId}}
        x={{this.pattern.x}}
        y={{this.pattern.y}}
        width={{this.pattern.width}}
        height={{this.pattern.height}}
        patternTransform={{this.pattern.transform}}
        patternUnits="userSpaceOnUse"
      >
        {{#if this.isDots}}
          <circle
            class={{this.patternClass}}
            cx={{this.pattern.radius}}
            cy={{this.pattern.radius}}
            r={{this.pattern.radius}}
          />
        {{else}}
          <path class={{this.patternClass}} stroke-width={{if @lineWidth @lineWidth 1}} d={{this.pattern.linePath}} />
        {{/if}}
      </pattern>
      <rect x={{if @x @x 0}} y={{if @y @y 0}} width="100%" height="100%" fill={{this.fill}} />
      {{yield this.patternId}}
    </svg>
  </template>
}
