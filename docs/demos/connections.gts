import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type { TOC } from '@ember/component/template-only';
import {
  addEdge,
  ConnectionLineType,
  EmberFlow,
  Handle,
  MarkerType,
  Position,
  type Connection,
  type Edge,
  type EdgeChangeset,
  type Node,
  type NodeChangeset,
  type NodeProps,
} from 'ember-xyflow';

/** Two inputs on the left, one output on the right. Input "a" accepts a single edge. */
const MixerNode: TOC<{ Args: NodeProps<Node<{ label: string }>> }> = <template>
  <Handle @type="target" @position={{Position.Left}} @id="a" @isConnectable="single" style="top: 30%" />
  <Handle @type="target" @position={{Position.Left}} @id="b" style="top: 70%" />
  <div style="padding: 24px 16px; font-size: 12px">{{@data.label}}</div>
  <Handle @type="source" @position={{Position.Right}} />
</template>;

const nodeTypes = { mixer: MixerNode };

const side = { sourcePosition: Position.Right, targetPosition: Position.Left };

const connectionLineType = ConnectionLineType.SmoothStep;
const connectionLineStyle = { stroke: '#f5a524', strokeWidth: 2 };
const defaultEdgeOptions = { markerEnd: { type: MarkerType.ArrowClosed } };

export default class ConnectionsFlow extends Component {
  @tracked nodes: Node[] = [
    { id: '1', type: 'input', position: { x: 0, y: 0 }, data: { label: 'Source 1' }, ...side },
    { id: '2', type: 'input', position: { x: 0, y: 120 }, data: { label: 'Source 2' }, ...side },
    {
      id: 'mix',
      type: 'mixer',
      position: { x: 240, y: 50 },
      data: { label: 'Mixer (a: one edge, b: many)' },
      style: { background: 'var(--vp-c-bg-soft)', border: '1px solid #777', borderRadius: '6px' },
    },
    { id: 'out', type: 'output', position: { x: 500, y: 60 }, data: { label: 'Output' }, ...side },
  ];

  @tracked edges: Edge[] = [];
  @tracked log = 'Drag from a handle, or click one handle and then another.';

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));

  // addEdge builds the edge (id included) and skips duplicates.
  onConnect = (connection: Connection) => {
    this.edges = addEdge(connection, this.edges);
    this.log = `connected ${connection.source} -> ${connection.target}${connection.targetHandle ? ` (${connection.targetHandle})` : ''}`;
  };

  // No edges from a node to itself.
  isValidConnection = (connection: Connection | Edge) => connection.source !== connection.target;

  <template>
    <EmberFlow
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @nodeTypes={{nodeTypes}}
      @onNodesChange={{this.onNodesChange}}
      @onEdgesChange={{this.onEdgesChange}}
      @onConnect={{this.onConnect}}
      @isValidConnection={{this.isValidConnection}}
      @connectionLineType={{connectionLineType}}
      @connectionLineStyle={{connectionLineStyle}}
      @defaultEdgeOptions={{defaultEdgeOptions}}
      @fitView={{true}}
    >
      <div class="demo-log">{{this.log}}</div>
    </EmberFlow>
  </template>
}
