import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render, settled, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { EmberFlow, EmberFlowProvider, useEmberFlow, useNodes, type Node, type NodeChangeset } from '#src/index.ts';
import { on } from '@ember/modifier';
import { hash } from '@ember/helper';
import 'ember-xyflow/style.css';

const measured = () =>
  waitUntil(() => {
    const nodes = [...document.querySelectorAll<HTMLElement>('.ember-flow__node')];
    return nodes.length > 0 && nodes.every((n) => n.style.visibility === 'visible');
  });

class Sidebar extends Component {
  nodes = useNodes(this);
  flow = useEmberFlow(this);
  get labels() {
    return this.nodes.current.map((n) => String(n.data.label)).join(',');
  }
  add = () => this.flow.addNodes({ id: 'c', position: { x: 0, y: 200 }, data: { label: 'C' } });
  <template>
    <aside data-test-sidebar>{{this.labels}}</aside>
    <button type="button" data-test-add {{on "click" this.add}}>add</button>
  </template>
}


module('Integration | EmberFlowProvider', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  test('components beside a managed flow share its state', async function (assert) {
    const initialNodes: Node[] = [
      { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
      { id: 'b', position: { x: 200, y: 0 }, data: { label: 'B' } },
    ];
    await render(
      <template>
        <EmberFlowProvider @initialNodes={{initialNodes}}>
          <Sidebar />
          <div style="height: 400px"><EmberFlow /></div>
        </EmberFlowProvider>
      </template>,
    );
    await measured();
    assert.dom('[data-test-sidebar]').hasText('A,B');
    assert.dom('.ember-flow__node').exists({ count: 2 });

    await click('[data-test-add]');
    await settled();
    assert.dom('.ember-flow__node').exists({ count: 3 });
    assert.dom('[data-test-sidebar]').hasText('A,B,C');
  });

  test('a controlled flow inside the provider; a sidebar rendered before it sees its nodes', async function (assert) {
    class State {
      @tracked nodes: Node[] = [{ id: 'x', position: { x: 0, y: 0 }, data: { label: 'X' } }];
      onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
    }
    const state = new State();
    class Shown {
      @tracked flow = true;
    }
    const shown = new Shown();
    await render(
      <template>
        <EmberFlowProvider>
          <Sidebar />
          {{#if shown.flow}}
            <div style="height: 400px">
              <EmberFlow @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}} @defaultViewport={{hash x=10 y=20 zoom=1}} />
            </div>
          {{/if}}
        </EmberFlowProvider>
      </template>,
    );
    await measured();
    assert.dom('[data-test-sidebar]').hasText('X');
    assert.dom('.ember-flow__viewport').hasAttribute('style', /translate\(10px, ?20px\) scale\(1\)/);

    await click('[data-test-add]');
    await settled();
    assert.strictEqual(state.nodes.length, 2, 'addNodes from outside reached the controlled nodes');
    assert.dom('[data-test-sidebar]').hasText('X,C');

    // the state outlives the flow
    shown.flow = false;
    await settled();
    assert.dom('[data-test-sidebar]').hasText('X,C');
    shown.flow = true;
    await settled();
    await measured();
    assert.dom('.ember-flow__node').exists({ count: 2 });
  });
});
