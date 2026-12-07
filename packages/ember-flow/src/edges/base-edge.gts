import type { TOC } from '@ember/component/template-only';
import type { Styles } from '../types.ts';
import { styleString } from '../utils/style.ts';

export interface BaseEdgeSignature {
  Element: Element;
  Args: {
    id?: string;
    path: string;
    labelX?: number;
    labelY?: number;
    label?: string;
    labelStyle?: Styles;
    labelShowBg?: boolean;
    labelBgStyle?: Styles;
    labelBgPadding?: [number, number];
    labelBgBorderRadius?: number;
    style?: Styles;
    markerStart?: string;
    markerEnd?: string;
    interactionWidth?: number;
  };
}

const style = (s?: Styles) => (s ? styleString(s) : undefined);
const interaction = (width?: number) => (width === undefined ? 20 : width);

/** The visible path plus a wider invisible interaction path. Edge labels land in M3. */
const BaseEdge: TOC<BaseEdgeSignature> = <template>
  <path
    id={{@id}}
    d={{@path}}
    class="ember-flow__edge-path"
    style={{style @style}}
    marker-end={{@markerEnd}}
    marker-start={{@markerStart}}
    ...attributes
  />
  {{#let (interaction @interactionWidth) as |width|}}
    {{#if width}}
      <path d={{@path}} fill="none" stroke-opacity="0" stroke-width={{width}} class="ember-flow__edge-interaction" />
    {{/if}}
  {{/let}}
</template>;

export default BaseEdge;
