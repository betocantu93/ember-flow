import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import {
  Background,
  EmberFlow,
  Handle,
  Position,
  useEmberFlow,
  type Connection,
  type Edge,
  type FlowStore,
  type Node,
  type NodeProps,
} from 'ember-xyflow';

type NumberData = { label: string; value: number };
type OperatorData = { op: 'sum' | 'product' };
type CalcNode = Node<NumberData, 'number'> | Node<OperatorData, 'operator'> | Node<Record<string, never>, 'result'>;

/**
 * A node's value, computed from the graph: numbers hold one, operators combine the values wired
 * into their "a" and "b" handles. Reading `flow.edges` and `flow.getNode` inside a getter is what
 * makes it reactive: move a slider or rewire an edge and every value downstream updates.
 */
function valueOf(flow: FlowStore, id: string | undefined, seen = new Set<string>()): number | undefined {
  if (!id || seen.has(id)) return undefined; // unconnected, or a cycle
  seen.add(id);
  const node = flow.getNode(id) as CalcNode | undefined;
  if (!node) return undefined;
  const input = (handle?: string) => {
    const edge = flow.edges.find((e) => e.target === id && (handle === undefined || e.targetHandle === handle));
    return valueOf(flow, edge?.source, new Set(seen));
  };
  switch (node.type) {
    case 'number':
      return node.data.value;
    case 'result':
      return input();
    case 'operator': {
      const a = input('a');
      const b = input('b');
      if (a === undefined || b === undefined) return undefined;
      return node.data.op === 'sum' ? a + b : a * b;
    }
  }
}

const format = (value: number | undefined) => (value === undefined ? '—' : Number(value.toFixed(2)).toLocaleString());

class NumberNode extends Component<{ Args: NodeProps<Node<NumberData, 'number'>> }> {
  flow = useEmberFlow(this);
  onInput = (event: Event) => {
    this.flow.updateNodeData(this.args.id, { value: Number((event.target as HTMLInputElement).value) });
  };
  <template>
    <div class="calc-node">
      <div class="calc-node__header">
        <span>{{@data.label}}</span>
        <output class="calc-node__value">{{@data.value}}</output>
      </div>
      <input class="nodrag calc-node__slider" type="range" min="0" max="20" value={{@data.value}} aria-label={{@data.label}} {{on "input" this.onInput}} />
    </div>
    <Handle @type="source" @position={{Position.Right}} />
  </template>
}

class OperatorNode extends Component<{ Args: NodeProps<Node<OperatorData, 'operator'>> }> {
  flow = useEmberFlow(this);
  get symbol() {
    return this.args.data.op === 'sum' ? '+' : '×';
  }
  get value() {
    return format(valueOf(this.flow, this.args.id));
  }
  <template>
    <Handle @type="target" @position={{Position.Left}} @id="a" @isConnectable="single" style="top: 30%" />
    <Handle @type="target" @position={{Position.Left}} @id="b" @isConnectable="single" style="top: 70%" />
    <div class="calc-node calc-node--operator">
      <span class="calc-node__symbol">{{this.symbol}}</span>
      <span class="calc-node__value">{{this.value}}</span>
    </div>
    <Handle @type="source" @position={{Position.Right}} />
  </template>
}

class ResultNode extends Component<{ Args: NodeProps<Node<Record<string, never>, 'result'>> }> {
  flow = useEmberFlow(this);
  get value() {
    return format(valueOf(this.flow, this.args.id));
  }
  <template>
    <Handle @type="target" @position={{Position.Left}} @isConnectable="single" />
    <div class="calc-node calc-node--result">
      <span class="calc-node__label">Result</span>
      <span class="calc-node__big">{{this.value}}</span>
    </div>
  </template>
}

const nodeTypes = { number: NumberNode, operator: OperatorNode, result: ResultNode };

const nodes: CalcNode[] = [
  { id: 'x', type: 'number', position: { x: 0, y: 0 }, data: { label: 'x', value: 4 } },
  { id: 'y', type: 'number', position: { x: 0, y: 110 }, data: { label: 'y', value: 6 } },
  { id: 'z', type: 'number', position: { x: 0, y: 260 }, data: { label: 'z', value: 3 } },
  { id: 'sum', type: 'operator', position: { x: 260, y: 50 }, data: { op: 'sum' } },
  { id: 'product', type: 'operator', position: { x: 470, y: 170 }, data: { op: 'product' } },
  { id: 'result', type: 'result', position: { x: 690, y: 150 }, data: {} },
];

const edges: Edge[] = [
  { id: 'x-sum', source: 'x', target: 'sum', targetHandle: 'a' },
  { id: 'y-sum', source: 'y', target: 'sum', targetHandle: 'b' },
  { id: 'sum-product', source: 'sum', target: 'product', targetHandle: 'a' },
  { id: 'z-product', source: 'z', target: 'product', targetHandle: 'b' },
  { id: 'product-result', source: 'product', target: 'result', animated: true },
];

const fitViewOptions = { padding: '12%' };

export default class Computing extends Component {
  flow?: FlowStore;
  onInit = (flow: FlowStore) => (this.flow = flow);
  // managed edges: connecting adds an edge, the "single" handles keep one input each
  onConnect = (connection: Connection) =>
    this.flow?.addEdges({ ...connection, id: `${connection.source}-${connection.target}-${connection.targetHandle ?? ''}` });

  <template>
    <EmberFlow
      class="wf-flow"
      @nodes={{nodes}}
      @edges={{edges}}
      @nodeTypes={{nodeTypes}}
      @onInit={{this.onInit}}
      @onConnect={{this.onConnect}}
      @fitView={{true}}
      @fitViewOptions={{fitViewOptions}}
    >
      <Background @gap={{18}} />
    </EmberFlow>
  </template>
}
