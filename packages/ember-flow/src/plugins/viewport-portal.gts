import Component from '@glimmer/component';
import { consumeStore } from '../context.ts';

/** Renders its block inside the viewport, so it pans and zooms with the nodes. */
export default class ViewportPortal extends Component<{ Blocks: { default: [] } }> {
  store = consumeStore(this);

  get target(): Element | null {
    return this.store.domNode?.querySelector('.ember-flow__viewport-portal') ?? null;
  }

  <template>
    {{#if this.target}}
      {{#in-element this.target insertBefore=null}}{{yield}}{{/in-element}}
    {{/if}}
  </template>
}
