import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import type { TOC } from '@ember/component/template-only';
import { EmberFlow, FlowContext, Handle, Position, type Edge, type Node, type NodeProps } from '#src/index.ts';
import 'ember-xyflow/style.css';

module('Integration | FlowContext and onError', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  test('FlowContext gives template-only nodes the flow and their id', async function (assert) {
    const CountNode: TOC<{ Args: NodeProps }> = <template>
      <FlowContext as |ctx|>
        <span data-test-ctx>{{ctx.nodeId}} of {{ctx.flow.nodes.length}}</span>
      </FlowContext>
    </template>;
    const nodeTypes = { count: CountNode };
    const nodes: Node[] = [
      { id: 'a', type: 'count', position: { x: 0, y: 0 }, data: {} },
      { id: 'b', position: { x: 200, y: 0 }, data: { label: 'B' } },
    ];
    await render(<template><EmberFlow @nodes={{nodes}} @nodeTypes={{nodeTypes}} /></template>);
    assert.dom('[data-test-ctx]').hasText('a of 2');
  });

  test('onError reports React Flow codes: unknown node and edge types, missing handles, markers, Handle outside a node', async function (assert) {
    const errors: string[] = [];
    const onError = (code: string) => errors.push(code);
    const nodes: Node[] = [
      { id: 'a', type: 'nope', position: { x: 0, y: 0 }, data: { label: 'A' } },
      { id: 'b', position: { x: 0, y: 200 }, data: { label: 'B' } },
      { id: 'a', position: { x: 300, y: 0 }, data: { label: 'dup' } },
    ];
    const edges: Edge[] = [
      { id: 'a-b', type: 'missing', source: 'a', target: 'b' },
      { id: 'a-b-handle', source: 'a', target: 'b', sourceHandle: 'no-such-handle' },
      { id: 'b-a-marker', source: 'b', target: 'a', markerEnd: 'diamond' as never },
    ];
    await render(
      <template>
        <EmberFlow @nodes={{nodes}} @edges={{edges}} @onError={{onError}}>
          <Handle @type="source" @position={{Position.Top}} />
        </EmberFlow>
      </template>,
    );
    await waitUntil(() => errors.includes('008'), { timeoutMessage: `got ${errors.join(',')}` });
    await settled();
    for (const code of ['003', '008', '009', '010', '011', '015']) {
      assert.true(errors.includes(code), `reported ${code}`);
    }
    assert.strictEqual(errors.filter((c) => c === '003').length, 1, 'reported once, not on every render');
  });
});
