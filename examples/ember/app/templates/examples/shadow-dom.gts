import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import { modifier } from 'ember-modifier';
import { EmberFlow, type Node } from 'ember-xyflow';
import flowStyles from 'ember-xyflow/style.css?inline';

const hostStyle = htmlSafe('height: 400px');

/** Port of upstream examples/vue ShadowDom/ShadowDomExample.vue. */
export default class ShadowDomExample extends Component {
  nodes: Node[] = [{ id: 'a', position: { x: 40, y: 40 }, data: { label: 'Node A' } }];
  @tracked container: HTMLDivElement | null = null;
  @tracked lastClick = 'No clicks';

  attachShadow = modifier((host: HTMLDivElement) => {
    const root = host.shadowRoot ?? host.attachShadow({ mode: 'open' });
    const style = document.createElement('style');
    style.textContent = flowStyles;
    const target = document.createElement('div');
    target.style.height = '100%';
    root.replaceChildren(style, target);
    // a modifier runs after render: writing tracked state here starts a new render, not a backtrack
    queueMicrotask(() => (this.container = target));
  });

  onNodeClick = ({ node }: { node: Node }) => {
    this.lastClick = `Node ${node.id}`;
  };

  onPaneClick = () => {
    this.lastClick = 'Pane';
  };

  <template>
    <output data-testid="last-click">{{this.lastClick}}</output>
    <div style={{hostStyle}} {{this.attachShadow}}></div>
    {{#if this.container}}
      {{#in-element this.container insertBefore=null}}
        {{! a high drag threshold lets the e2e test release the mouse outside the node without dragging it }}
        <EmberFlow
          @nodes={{this.nodes}}
          @nodeDragThreshold={{20}}
          @onNodeClick={{this.onNodeClick}}
          @onPaneClick={{this.onPaneClick}}
        />
      {{/in-element}}
    {{/if}}
  </template>
}
