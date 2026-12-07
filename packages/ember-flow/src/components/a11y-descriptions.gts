import type { TOC } from '@ember/component/template-only';
import type { FlowStore } from '../store/flow-store.ts';
import { ARIA_EDGE_DESC_KEY, ARIA_LIVE_MESSAGE, ARIA_NODE_DESC_KEY } from '../utils/a11y.ts';
import { htmlSafe } from '@ember/template';

const label = (store: FlowStore, key: string) => (store.ariaLabelConfig as unknown as Record<string, string>)[key];

const liveStyle = htmlSafe(
  'position: absolute; width: 1px; height: 1px; margin: -1px; border: 0; padding: 0; overflow: hidden; clip: rect(0px, 0px, 0px, 0px); clip-path: inset(100%);',
);
const hidden = htmlSafe('display: none');

/** Screen-reader descriptions for nodes and edges, and the aria-live region for keyboard moves. */
const A11yDescriptions: TOC<{ Args: { store: FlowStore } }> = <template>
  <div id="{{ARIA_NODE_DESC_KEY}}-{{@store.id}}" style={{hidden}}>
    {{#if @store.disableKeyboardA11y}}
      {{label @store "node.a11yDescription.default"}}
    {{else}}
      {{label @store "node.a11yDescription.keyboardDisabled"}}
    {{/if}}
  </div>
  <div id="{{ARIA_EDGE_DESC_KEY}}-{{@store.id}}" style={{hidden}}>
    {{label @store "edge.a11yDescription.default"}}
  </div>
  {{#unless @store.disableKeyboardA11y}}
    <div id="{{ARIA_LIVE_MESSAGE}}-{{@store.id}}" aria-live="assertive" aria-atomic="true" style={{liveStyle}}>
      {{@store.ariaLiveMessage}}
    </div>
  {{/unless}}
</template>;

export default A11yDescriptions;
