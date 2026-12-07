import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render, settled, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import {
  EmberFlow,
  useEmberFlow,
  useNodeConnections,
  useNodesData,
  type Edge,
  type EdgeChangeset,
  type Node,
  type NodeChangeset,
  type NodeProps,
} from '#src/index.ts';
import type { FlowStore } from '#src/store/flow-store.ts';
import 'ember-xyflow/style.css';

const measured = () =>
  waitUntil(() => [...document.querySelectorAll<HTMLElement>('.ember-flow__node')].every((n) => n.style.visibility === 'visible'));

class Controlled {
  @tracked nodes: Node[];
  @tracked edges: Edge[];
  nodeChanges: NodeChangeset<Node>[] = [];
  constructor(nodes: Node[], edges: Edge[] = []) {
    this.nodes = nodes;
    this.edges = edges;
  }
  onNodesChange = (changes: NodeChangeset<Node>) => {
    this.nodeChanges.push(changes);
    this.nodes = changes.applyTo(this.nodes);
  };
  onEdgesChange = (changes: EdgeChangeset<Edge>) => {
    this.edges = changes.applyTo(this.edges);
  };
}

module('Integration | interaction', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  test('clicking a node selects it, a pane click clears the selection', async function (assert) {
    const state = new Controlled([
      { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
      { id: 'b', position: { x: 200, y: 0 }, data: { label: 'B' } },
    ]);
    // nodeDragThreshold > 0: the click handler (not XYDrag's mousedown) selects
    await render(
      <template>
        <EmberFlow
          @nodes={{state.nodes}}
          @onNodesChange={{state.onNodesChange}}
          @nodeDragThreshold={{5}}
        />
      </template>,
    );
    await measured();

    await click('.ember-flow__node[data-id="a"]');
    assert.dom('.ember-flow__node[data-id="a"]').hasClass('selected');
    assert.true(state.nodes.find((n) => n.id === 'a')?.selected, 'the change reached the controlled nodes');

    await click('.ember-flow__node[data-id="b"]');
    assert.dom('.ember-flow__node[data-id="a"]').doesNotHaveClass('selected', 'single selection replaces');
    assert.dom('.ember-flow__node[data-id="b"]').hasClass('selected');

    await click('.ember-flow__pane');
    assert.dom('.ember-flow__node.selected').doesNotExist();
  });

  test('the delete key removes the selected node and its edges', async function (assert) {
    const state = new Controlled(
      [
        { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' }, selected: true },
        { id: 'b', position: { x: 0, y: 100 }, data: { label: 'B' } },
      ],
      [{ id: 'a-b', source: 'a', target: 'b' }],
    );
    let deleted: { nodes: Node[]; edges: Edge[] } | undefined;
    const onDelete = (params: { nodes: Node[]; edges: Edge[] }) => (deleted = params);
    await render(
      <template>
        <EmberFlow
          @nodes={{state.nodes}}
          @edges={{state.edges}}
          @onNodesChange={{state.onNodesChange}}
          @onEdgesChange={{state.onEdgesChange}}
          @onDelete={{onDelete}}
        />
      </template>,
    );
    await measured();

    // a native event: test-helpers' triggerKeyEvent does not set what the key matcher reads
    const pane = document.querySelector('.ember-flow__pane')!;
    pane.dispatchEvent(new KeyboardEvent('keydown', { key: 'Backspace', code: 'Backspace', bubbles: true }));
    pane.dispatchEvent(new KeyboardEvent('keyup', { key: 'Backspace', code: 'Backspace', bubbles: true }));
    await waitUntil(() => state.nodes.length === 1);
    await settled();

    assert.deepEqual(
      state.nodes.map((n) => n.id),
      ['b'],
    );
    assert.strictEqual(state.edges.length, 0, 'connected edge removed too');
    assert.deepEqual(deleted?.nodes.map((n) => n.id), ['a']);
    assert.dom('.ember-flow__node[data-id="a"]').doesNotExist();
  });

  test('setNodes on a controlled flow emits add/replace/remove changes', async function (assert) {
    const state = new Controlled([{ id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } }]);
    let flow!: FlowStore;
    const capture = (instance: FlowStore) => {
      flow = instance;
    };
    await render(
      <template>
        <EmberFlow @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}} as |f|>
          {{capture f}}
        </EmberFlow>
      </template>,
    );
    await measured();
    state.nodeChanges = [];

    flow.addNodes({ id: 'b', position: { x: 0, y: 100 }, data: { label: 'B' } });
    flow.updateNodeData('a', { label: 'A2' });
    await settled();

    // measurement may add `dimensions` changes in between; the diff itself is what's under test
    const types = state.nodeChanges
      .flatMap((c) => c.toArray().map((change) => change.type))
      .filter((type) => type === 'add' || type === 'replace' || type === 'remove');
    assert.deepEqual(types, ['add', 'replace']);
    assert.dom('.ember-flow__node[data-id="a"]').hasText('A2');
    assert.dom('.ember-flow__node[data-id="b"]').exists();
  });

  test('hooks resolve the flow from inside a custom node', async function (assert) {
    class Probe extends Component<{ Args: NodeProps }> {
      flow = useEmberFlow(this);
      connections = useNodeConnections(this, { handleType: 'target' });
      data = useNodesData(this, 'a');

      get summary() {
        return `${this.flow.id}|${this.connections.current.length}|${String(this.data.current?.data.label)}`;
      }

      <template><span class="probe">{{this.summary}}</span></template>
    }
    const nodes: Node[] = [
      { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
      { id: 'p', type: 'probe', position: { x: 0, y: 100 }, data: {} },
    ];
    const edges: Edge[] = [{ id: 'a-p', source: 'a', target: 'p' }];
    const nodeTypes = { probe: Probe };
    await render(<template><EmberFlow @id="hooks" @nodes={{nodes}} @edges={{edges}} @nodeTypes={{nodeTypes}} /></template>);
    await measured();
    assert.dom('.probe').hasText('hooks|1|A');
  });

  test('edges: click selects, labels and markers render, simplebezier draws', async function (assert) {
    const state = new Controlled(
      [
        { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
        { id: 'b', position: { x: 0, y: 200 }, data: { label: 'B' } },
      ],
      [
        {
          id: 'a-b',
          source: 'a',
          target: 'b',
          type: 'simplebezier',
          label: 'hello',
          markerEnd: { type: 'arrowclosed' as never },
        },
      ],
    );
    let clicked: string | undefined;
    const onEdgeClick = ({ edge }: { edge: Edge }) => (clicked = edge.id);
    await render(
      <template>
        <EmberFlow
          @id="e"
          @nodes={{state.nodes}}
          @edges={{state.edges}}
          @onNodesChange={{state.onNodesChange}}
          @onEdgesChange={{state.onEdgesChange}}
          @onEdgeClick={{onEdgeClick}}
        />
      </template>,
    );
    await measured();
    await waitUntil(() => document.querySelector('.ember-flow__edge-textwrapper[visibility="visible"]'));

    assert.dom('.ember-flow__edge-simplebezier .ember-flow__edge-path').hasAttribute('d', /^M.* C/);
    assert.dom('.ember-flow__edge-text').hasText('hello');
    assert.dom('marker#e__type\\=arrowclosed').exists();

    await click('.ember-flow__edge[data-id="a-b"]');
    assert.dom('.ember-flow__edge[data-id="a-b"]').hasClass('selected');
    assert.true(state.edges[0]?.selected, 'selection reached the controlled edges');
    assert.strictEqual(clicked, 'a-b');
  });
  test('onInit and onNodesInitialized fire once; a controlled @viewport moves the pane', async function (assert) {
    const state = new Controlled([{ id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } }]);
    const calls: string[] = [];
    let instance: FlowStore | undefined;
    const onInit = (store: FlowStore) => {
      instance = store;
      calls.push('init');
    };
    const onNodesInitialized = (nodes: Node[]) => calls.push(`nodes:${nodes.length}`);
    class View {
      @tracked viewport = { x: 0, y: 0, zoom: 1 };
    }
    const view = new View();
    await render(
      <template>
        <EmberFlow
          @nodes={{state.nodes}}
          @onNodesChange={{state.onNodesChange}}
          @viewport={{view.viewport}}
          @onInit={{onInit}}
          @onNodesInitialized={{onNodesInitialized}}
        />
      </template>,
    );
    await measured();
    await settled();
    assert.deepEqual(calls.sort(), ['init', 'nodes:1']);
    assert.ok(instance?.getNodes, 'onInit receives the flow instance');

    view.viewport = { x: 50, y: 20, zoom: 2 };
    await settled();
    await waitUntil(() => instance!.getViewport().zoom === 2);
    assert.deepEqual(instance!.getViewport(), { x: 50, y: 20, zoom: 2 });
    assert.dom('.ember-flow__viewport').hasAttribute('style', /translate\(50px, ?20px\) scale\(2\)/);
    assert.deepEqual(calls.sort(), ['init', 'nodes:1'], 'no re-fire on viewport change');
  });

  test('onlyRenderVisibleElements mounts only what meets the pane', async function (assert) {
    const state = new Controlled(
      [
        { id: 'in', position: { x: 10, y: 10 }, data: { label: 'In' } },
        { id: 'far', position: { x: 5000, y: 5000 }, data: { label: 'Far' } },
        { id: 'far2', position: { x: 5200, y: 5000 }, data: { label: 'Far 2' } },
      ],
      [
        { id: 'in-far', source: 'in', target: 'far' },
        { id: 'far-far2', source: 'far', target: 'far2' },
      ],
    );
    let instance: FlowStore | undefined;
    const onInit = (store: FlowStore) => (instance = store);
    await render(
      <template>
        <EmberFlow
          @nodes={{state.nodes}}
          @edges={{state.edges}}
          @onNodesChange={{state.onNodesChange}}
          @onEdgesChange={{state.onEdgesChange}}
          @onlyRenderVisibleElements={{true}}
          @onInit={{onInit}}
        />
      </template>,
    );
    // nodes render once to be measured, then the off-screen ones unmount
    await waitUntil(() => document.querySelectorAll('.ember-flow__node').length === 1);
    assert.dom('.ember-flow__node[data-id="in"]').exists();
    assert.dom('.ember-flow__edge[data-id="in-far"]').exists('an edge spanning the pane stays');
    assert.dom('.ember-flow__edge[data-id="far-far2"]').doesNotExist();

    await instance!.setViewport({ x: -4900, y: -4900, zoom: 1 });
    await waitUntil(() => document.querySelector('.ember-flow__node[data-id="far2"]'));
    assert.dom('.ember-flow__node[data-id="in"]').doesNotExist();
    assert.dom('.ember-flow__node[data-id="far"]').exists();
    assert.dom('.ember-flow__edge[data-id="far-far2"]').exists();
  });
});
