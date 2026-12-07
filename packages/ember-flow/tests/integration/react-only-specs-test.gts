/**
 * QUnit ports of the vendored specs upstream runs only against React (connection-hooks,
 * nodes-data-hooks, measurement-race). Same scenarios; the assertions are the Ember equivalents.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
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
  type NodeConnection,
  type NodeProps,
} from '#src/index.ts';
import type { FlowStore } from '#src/store/flow-store.ts';
import 'ember-xyflow/style.css';

const visible = () =>
  waitUntil(() => {
    const nodes = [...document.querySelectorAll<HTMLElement>('.ember-flow__node')];
    return nodes.length > 0 && nodes.every((n) => n.style.visibility === 'visible');
  });

class Flow {
  @tracked nodes: Node[];
  @tracked edges: Edge[];
  constructor(nodes: Node[], edges: Edge[] = []) {
    this.nodes = nodes;
    this.edges = edges;
  }
  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));
}

module('Integration | React-only specs', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  // connection-hooks.spec.ts
  test('useNodeConnections reports added and removed connections, including the last one', async function (assert) {
    const events: string[] = [];
    let connections!: { current: NodeConnection[] };
    class ConnectionUpdatesNode extends Component<{ Args: NodeProps }> {
      connections = useNodeConnections(this, {
        id: 'a',
        onConnect: (c) => events.push(...c.map(({ edgeId }) => `connect:${edgeId}`)),
        onDisconnect: (c) => events.push(...c.map(({ edgeId }) => `disconnect:${edgeId}`)),
      });
      constructor(owner: unknown, args: NodeProps) {
        super(owner as never, args as never);
        connections = this.connections;
      }
      get ids() {
        return this.connections.current.map(({ edgeId }) => edgeId).join(',');
      }
      <template><output data-test-connections>{{this.ids}}</output></template>
    }
    const nodeTypes = { probe: ConnectionUpdatesNode };
    const state = new Flow(
      [
        { id: 'probe', type: 'probe', position: { x: 0, y: 300 }, data: {} },
        { id: 'a', position: { x: 0, y: 0 }, data: { label: 'a' } },
        { id: 'b', position: { x: 200, y: 0 }, data: { label: 'b' } },
        { id: 'c', position: { x: 400, y: 0 }, data: { label: 'c' } },
      ],
      [{ id: 'ab', source: 'a', target: 'b' }],
    );
    await render(
      <template>
        <EmberFlow
          @nodes={{state.nodes}}
          @edges={{state.edges}}
          @onNodesChange={{state.onNodesChange}}
          @onEdgesChange={{state.onEdgesChange}}
          @nodeTypes={{nodeTypes}}
        />
      </template>,
    );
    await visible();
    assert.dom('[data-test-connections]').hasText('ab');
    // the connections present when the hook first runs are its baseline, as in React
    assert.deepEqual(events, ['connect:ab']);
    events.length = 0;

    state.edges = [...state.edges, { id: 'ac', source: 'a', target: 'c' }];
    await settled();
    assert.dom('[data-test-connections]').hasText('ab,ac');
    assert.deepEqual(events, ['connect:ac']);

    state.edges = state.edges.filter(({ id }) => id !== 'ab');
    await settled();
    assert.dom('[data-test-connections]').hasText('ac');
    assert.deepEqual(events, ['connect:ac', 'disconnect:ab']);

    state.edges = [];
    await settled();
    assert.dom('[data-test-connections]').hasText('');
    assert.strictEqual(connections.current.length, 0);
    assert.deepEqual(events, ['connect:ac', 'disconnect:ab', 'disconnect:ac']);
  });

  // nodes-data-hooks.spec.ts
  test('useNodesData keeps its value across position and selection changes, updates for data', async function (assert) {
    const seen: unknown[] = [];
    class DataUpdatesNode extends Component<{ Args: NodeProps }> {
      flow = useEmberFlow(this);
      node = useNodesData<Node<{ value?: string }>>(this, 'a');
      nodes = useNodesData<Node<{ value?: string }>>(this, ['a', 'b']);
      // the probe has no incoming connection, so there is no source id to look up
      incoming = useNodeConnections(this, { handleType: 'target' });
      sourceNode = useNodesData(this, () => this.incoming.current[0]?.source);
      get value() {
        seen.push(this.node.current);
        return String(this.node.current?.data.value ?? 'missing');
      }
      get list() {
        return this.nodes.current.map(({ id, data }) => `${id}:${data.value ?? ''}`).join(',');
      }
      get source() {
        return JSON.stringify(this.sourceNode.current);
      }
      <template>
        <output data-test-node-data>{{this.value}}</output>
        <output data-test-nodes-data>{{this.list}}</output>
        <output data-test-source-node-data>{{this.source}}</output>
      </template>
    }
    const nodeTypes = { dataUpdates: DataUpdatesNode };
    const state = new Flow([
      { id: 'probe', type: 'dataUpdates', data: {}, position: { x: 0, y: 0 }, selectable: false, draggable: false },
      { id: 'a', data: { value: 'initial' }, position: { x: 0, y: 150 } },
      { id: 'b', data: {}, position: { x: 200, y: 150 } },
    ]);
    let flow!: FlowStore;
    const onInit = (store: FlowStore) => (flow = store);
    await render(
      <template>
        <EmberFlow @nodes={{state.nodes}} @onNodesChange={{state.onNodesChange}} @nodeTypes={{nodeTypes}} @onInit={{onInit}} />
      </template>,
    );
    await visible();
    assert.dom('[data-test-node-data]').hasText('initial');
    assert.dom('[data-test-nodes-data]').hasText('a:initial,b:');
    assert.dom('[data-test-source-node-data]').hasText('null', 'no id gives null');
    const textNode = document.querySelector('[data-test-node-data]')!.firstChild;
    const first = seen.at(-1);

    flow.setNodes((nodes) => nodes.map((n) => (n.id === 'a' ? { ...n, position: { x: n.position.x + 10, y: n.position.y } } : n)));
    await settled();
    assert.dom('.ember-flow__node[data-id="a"]').hasStyle({ transform: 'matrix(1, 0, 0, 1, 10, 150)' });
    flow.setNodes((nodes) => nodes.map((n) => (n.id === 'a' ? { ...n, selected: !n.selected } : n)));
    await settled();
    assert.dom('.ember-flow__node[data-id="a"]').hasClass('selected');
    // React counts renders; the Ember equivalent: the value keeps its identity, so the DOM is untouched
    assert.true(seen.every((value) => value === first), 'moving and selecting did not produce a new value');
    assert.strictEqual(document.querySelector('[data-test-node-data]')!.firstChild, textNode, 'same text node');

    flow.updateNodeData('a', { value: 'updated' });
    await settled();
    assert.dom('[data-test-node-data]').hasText('updated');
    assert.dom('[data-test-nodes-data]').hasText('a:updated,b:');
  });

  // measurement-race.spec.ts
  for (const explicitDimensions of [false, true]) {
    test(`stale nodes arriving after measurement recover handle bounds (explicit dimensions=${explicitDimensions})`, async function (assert) {
      const errors: unknown[] = [];
      const onError = (event: ErrorEvent) => errors.push(event.error);
      window.addEventListener('error', onError);
      const state = new Flow([], [{ id: 'a-b', source: 'a', target: 'b' }]);
      let flow!: FlowStore;
      const onInit = (store: FlowStore) => (flow = store);
      await render(
        <template>
          <EmberFlow
            @nodes={{state.nodes}}
            @edges={{state.edges}}
            @onNodesChange={{state.onNodesChange}}
            @onEdgesChange={{state.onEdgesChange}}
            @onInit={{onInit}}
          />
        </template>,
      );
      await waitUntil(() => flow, { timeoutMessage: 'onInit' });
      const status = () => {
        const nodes = [...flow.nodeLookup.values()];
        const measured = nodes.filter((n) => n.measured.width && n.measured.height).length;
        const ready = nodes.filter((n) => n.internals.handleBounds).length;
        return `${measured} measured, ${ready} ready`;
      };
      const ready = () => waitUntil(() => status() === '2 measured, 2 ready', { timeoutMessage: 'ready' });
      const edgeShown = () => waitUntil(() => document.querySelector('.ember-flow__edge-path'), { timeoutMessage: 'edge' });

      const load = async () => {
        const stale: Node[] = ['a', 'b'].map((id, index) => ({
          id,
          data: { label: id.toUpperCase() },
          position: { x: 100 + index * 250, y: 100 + index * 150 },
          style: { width: 200, height: 40 },
          ...(explicitDimensions ? { width: 200, height: 40 } : {}),
        }));
        state.nodes = stale;
        await waitUntil(() => flow.nodeLookup.get('a')?.internals.handleBounds, { timeoutMessage: 'handleBounds' });
        // the race: the unmeasured objects arrive again once the nodes have been measured
        state.nodes = stale.map((node) => ({ ...node }));
      };

      await load();
      await ready();
      await edgeShown();
      assert.dom('.ember-flow__edge-path').exists({ count: 1 });

      await load();
      await ready();
      await edgeShown();

      // reset measurements
      state.nodes = state.nodes.map(({ measured: _measured, ...node }) => node);
      await ready();
      await edgeShown();

      state.nodes = state.nodes.map((node) => ({ ...node, hidden: !node.hidden }));
      await settled();
      assert.dom('.ember-flow__node').doesNotExist();
      assert.dom('.ember-flow__edge-path').doesNotExist();
      state.nodes = state.nodes.map((node) => ({ ...node, hidden: !node.hidden }));
      await settled();
      assert.dom('.ember-flow__node').exists({ count: 2 });
      await ready();
      await edgeShown();
      assert.strictEqual(status(), '2 measured, 2 ready');

      await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
      window.removeEventListener('error', onError);
      assert.deepEqual(errors, [], 'no errors');
    });
  }
});
