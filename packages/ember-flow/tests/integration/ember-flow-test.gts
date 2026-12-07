import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { EmberFlow, type Edge, type Node, type NodeChangeset } from '#src/index.ts';
import 'ember-xyflow/style.css';

const nodes: Node[] = [
  { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
  { id: 'b', position: { x: 0, y: 100 }, data: { label: 'B' } },
];
const edges: Edge[] = [{ id: 'a-b', source: 'a', target: 'b' }];

const measured = () =>
  waitUntil(() => [...document.querySelectorAll<HTMLElement>('.ember-flow__node')].every((n) => n.style.visibility === 'visible'));

module('Integration | <EmberFlow>', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  test('renders, measures nodes and draws edges (managed mode)', async function (assert) {
    await render(<template><EmberFlow @nodes={{nodes}} @edges={{edges}} /></template>);
    await measured();
    assert.dom('.ember-flow__node').exists({ count: 2 });
    assert.dom('.ember-flow__node[data-id="a"]').hasText('A');
    assert.dom('.ember-flow__handle').exists({ count: 4 });
    await waitUntil(() => document.querySelector('[data-id="a-b"] path'));
    assert.dom('.ember-flow__edge[data-id="a-b"] .ember-flow__edge-path').hasAttribute('d');
  });

  test('controlled mode hands a NodeChangeset to @onNodesChange', async function (assert) {
    class State {
      @tracked nodes = nodes;
      changes: NodeChangeset<Node>[] = [];
      onNodesChange = (changes: NodeChangeset<Node>) => {
        this.changes.push(changes);
        this.nodes = changes.applyTo(this.nodes);
      };
    }
    const state = new State();
    await render(<template><EmberFlow @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}} /></template>);
    await measured();
    assert.true(state.changes.length > 0, 'dimension changes were emitted');
    assert.true(state.nodes.every((n) => n.measured?.width), 'applying them stores the measured size');
  });

  test('explicit args win over @options', async function (assert) {
    const options = { minZoom: 0.1, maxZoom: 3, defaultViewport: { x: 10, y: 20, zoom: 0.5 } };
    await render(
      <template>
        <EmberFlow @nodes={{nodes}} @options={{options}} @defaultViewport={{hash x=1 y=2 zoom=1.5}} as |flow|>
          <span class="zoom">{{flow.transform.[2]}}</span>
          <span class="min">{{flow.minZoom}}</span>
        </EmberFlow>
      </template>,
    );
    await settled();
    assert.dom('.zoom').hasText('1.5');
    assert.dom('.min').hasText('0.1');
    assert.dom('.ember-flow__viewport').hasAttribute('style', /translate\(1px, 2px\) scale\(1\.5\)/);
  });

  test('two flows on one page are isolated', async function (assert) {
    const other: Node[] = [{ id: 'x', position: { x: 0, y: 0 }, data: { label: 'X' } }];
    await render(
      <template>
        <div style="height: 300px"><EmberFlow @id="one" @nodes={{nodes}} /></div>
        <div style="height: 300px"><EmberFlow @id="two" @nodes={{other}} /></div>
      </template>,
    );
    await measured();
    const [one, two] = document.querySelectorAll('.ember-flow');
    assert.strictEqual(one!.querySelectorAll('.ember-flow__node').length, 2);
    assert.strictEqual(two!.querySelectorAll('.ember-flow__node').length, 1);
    assert.dom('.ember-flow__handle[data-nodeid="x"]', two as Element).exists({ count: 2 });
  });
});
