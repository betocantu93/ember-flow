import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import {
  EmberFlow,
  type Edge,
  type EdgeChangeset,
  type Node,
  type NodeChangeset,
  type NodeDragEvent,
  type NodeMouseEvent,
} from 'ember-xyflow';

export default class InteractionFlow extends Component {
  @tracked nodes: Node[] = [
    { id: '1', type: 'input', position: { x: 0, y: 0 }, data: { label: 'Drag me' } },
    { id: '2', position: { x: -120, y: 110 }, data: { label: 'Click to select' } },
    { id: '3', position: { x: 120, y: 110 }, data: { label: 'Shift-drag the pane' } },
    { id: '4', type: 'output', position: { x: 0, y: 220 }, data: { label: 'Backspace deletes' } },
  ];

  @tracked edges: Edge[] = [
    { id: 'e1-2', source: '1', target: '2' },
    { id: 'e1-3', source: '1', target: '3' },
    { id: 'e2-4', source: '2', target: '4' },
    { id: 'e3-4', source: '3', target: '4' },
  ];

  @tracked log = 'nothing selected';

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));

  onSelectionChange = ({ nodes, edges }: { nodes: Node[]; edges: Edge[] }) => {
    const ids = [...nodes.map((n) => n.id), ...edges.map((e) => e.id)];
    this.log = ids.length ? `selected: ${ids.join(', ')}` : 'nothing selected';
  };

  onNodeDragStop = ({ node }: NodeDragEvent) => {
    this.log = `dropped ${node.id} at ${Math.round(node.position.x)}, ${Math.round(node.position.y)}`;
  };

  onNodeDoubleClick = ({ node }: NodeMouseEvent) => {
    this.log = `double-clicked ${node.id}`;
  };

  onDelete = ({ nodes, edges }: { nodes: Node[]; edges: Edge[] }) => {
    this.log = `deleted ${nodes.length} nodes, ${edges.length} edges`;
  };

  <template>
    <EmberFlow
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @onNodesChange={{this.onNodesChange}}
      @onEdgesChange={{this.onEdgesChange}}
      @onSelectionChange={{this.onSelectionChange}}
      @onNodeDragStop={{this.onNodeDragStop}}
      @onNodeDoubleClick={{this.onNodeDoubleClick}}
      @onDelete={{this.onDelete}}
      @fitView={{true}}
    >
      <div class="demo-log">{{this.log}}</div>
    </EmberFlow>
  </template>
}
