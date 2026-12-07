import Component from '@glimmer/component';
import { consumeStore } from '../context.ts';

/**
 * Renders its block as HTML in the viewport's edge-label layer, so custom edges can show
 * interactive labels (buttons, inputs) above the edges. Position the content yourself with a
 * `transform: translate(-50%, -50%) translate(${labelX}px, ${labelY}px)` style.
 */
export default class EdgeLabelRenderer extends Component<{ Blocks: { default: [] } }> {
  store = consumeStore(this);

  get target(): Element | null {
    return this.store.domNode?.querySelector('.ember-flow__edgelabel-renderer') ?? null;
  }

  <template>
    {{#if this.target}}
      {{#in-element this.target insertBefore=null}}{{yield}}{{/in-element}}
    {{/if}}
  </template>
}
