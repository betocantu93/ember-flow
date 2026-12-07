import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render, waitUntil } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import {
  Background,
  Controls,
  EmberFlow,
  MiniMap,
  NodeToolbar,
  Panel,
  type Node,
  type NodeChangeset,
  type NodeProps,
} from '#src/index.ts';
import type { TOC } from '@ember/component/template-only';
import type { FlowStore } from '#src/store/flow-store.ts';
import 'ember-xyflow/style.css';

const measured = () =>
  waitUntil(() => [...document.querySelectorAll<HTMLElement>('.ember-flow__node')].every((n) => n.style.visibility === 'visible'));

class State {
  @tracked nodes: Node[] = [
    { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
    { id: 'b', position: { x: 200, y: 100 }, data: { label: 'B' } },
  ];
  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
}

module('Integration | plugins', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  test('Background, Panel and MiniMap render inside the flow', async function (assert) {
    const state = new State();
    await render(
      <template>
        <EmberFlow @id="p" @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}}>
          <Background @id="bg" @gap={{20}} />
          <Panel @position="top-right">panel content</Panel>
          <MiniMap />
        </EmberFlow>
      </template>,
    );
    await measured();

    assert.dom('#pattern-pbg').hasAttribute('patternTransform', 'translate(-10,-10)');
    assert.dom('.ember-flow__panel.top.right').hasText('panel content');
    await waitUntil(() => document.querySelectorAll('.ember-flow__minimap-node').length === 2);
    assert.dom('.ember-flow__minimap-node').exists({ count: 2 });
    assert.dom('.ember-flow__minimap-mask').hasAttribute('d', /^M/);
  });

  test('Controls zoom and lock the flow', async function (assert) {
    const state = new State();
    let flow!: FlowStore;
    const capture = (instance: FlowStore) => {
      flow = instance;
    };
    await render(
      <template>
        <EmberFlow @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}} as |f|>
          {{capture f}}
          <Controls />
        </EmberFlow>
      </template>,
    );
    await measured();

    const zoom = flow.getZoom();
    await click('.ember-flow__controls-zoomin');
    await waitUntil(() => flow.getZoom() > zoom);
    assert.true(flow.getZoom() > zoom, 'zoomed in');

    await click('.ember-flow__controls-interactive');
    assert.false(flow.nodesDraggable);
    assert.false(flow.elementsSelectable);
    assert.dom('.ember-flow__node.draggable').doesNotExist();
  });

  test('NodeToolbar shows while its node is the only selected node', async function (assert) {
    const ToolbarNode: TOC<{ Args: NodeProps<Node<{ label: string }>> }> = <template>
      <NodeToolbar><button type="button" class="tb">toolbar</button></NodeToolbar>
      {{@data.label}}
    </template>;
    const state = new State();
    state.nodes = state.nodes.map((n) => ({ ...n, type: 'toolbar' }));
    const nodeTypes = { toolbar: ToolbarNode };
    await render(
      <template>
        <EmberFlow @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}} @nodeTypes={{nodeTypes}} />
      </template>,
    );
    await measured();

    assert.dom('.tb').doesNotExist();
    await click('.ember-flow__node[data-id="a"]');
    assert.dom('.ember-flow__renderer > .ember-flow__node-toolbar .tb').exists('rendered into the renderer, outside the node');
  });
});
