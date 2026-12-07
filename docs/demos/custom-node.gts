import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import {
  applyNodeChanges,
  EmberFlow,
  Handle,
  Position,
  type Edge,
  type Node,
  type NodeChangeset,
  type NodeProps,
} from 'ember-xyflow';

type ColorNodeData = { color: string; onChange: (id: string, color: string) => void };
type ColorNode = Node<ColorNodeData, 'color'>;

/** A custom node: any component whose args are NodeProps. Handles mark where edges attach. */
class ColorPickerNode extends Component<{ Args: NodeProps<ColorNode> }> {
  onInput = (event: Event) => {
    this.args.data.onChange(this.args.id, (event.target as HTMLInputElement).value);
  };

  <template>
    <Handle @type="target" @position={{Position.Left}} />
    <div class="color-node">
      <div>Custom color picker node: <strong>{{@data.color}}</strong></div>
      {{! "nodrag" keeps pointer events on the input from panning or dragging the flow }}
      <input class="nodrag" type="color" value={{@data.color}} {{on "input" this.onInput}} />
    </div>
    <Handle @type="source" @position={{Position.Right}} @id="a" />
  </template>
}

const nodeTypes = { color: ColorPickerNode };

export default class CustomNodeFlow extends Component {
  onChange = (id: string, color: string) => {
    // Immutable updates: new objects for the nodes that change, the same objects for the rest.
    this.nodes = this.nodes.map((node) => {
      if (node.id === id) return { ...node, data: { ...node.data, color } };
      if (node.id === 'out') return { ...node, data: { label: color }, style: { ...node.style, background: color } };
      return node;
    });
  };

  @tracked nodes: Node[] = [
    { id: 'in', type: 'input', position: { x: 0, y: 50 }, data: { label: 'Input' }, sourcePosition: Position.Right },
    {
      id: 'picker',
      type: 'color',
      position: { x: 220, y: 20 },
      data: { color: '#ff6b6b', onChange: this.onChange },
      style: {
        border: '1px solid #777',
        padding: '10px',
        borderRadius: '6px',
        background: 'white',
        color: '#222',
        fontSize: '12px',
      },
    },
    {
      id: 'out',
      type: 'output',
      position: { x: 560, y: 50 },
      data: { label: '#ff6b6b' },
      targetPosition: Position.Left,
      style: { background: '#ff6b6b' },
    },
  ];

  edges: Edge[] = [
    { id: 'in-picker', source: 'in', target: 'picker', animated: true },
    { id: 'picker-out', source: 'picker', sourceHandle: 'a', target: 'out', animated: true },
  ];

  onNodesChange = (changes: NodeChangeset<Node>) => {
    this.nodes = applyNodeChanges(this.nodes, changes);
  };

  <template>
    <EmberFlow
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @nodeTypes={{nodeTypes}}
      @onNodesChange={{this.onNodesChange}}
      @fitView={{true}}
    />
  </template>
}
