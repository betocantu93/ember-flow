import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import type { TOC } from '@ember/component/template-only';
import {
  Background,
  Controls,
  EmberFlow,
  Handle,
  MiniMap,
  NodeResizer,
  NodeToolbar,
  Panel,
  Position,
  useEmberFlow,
  type Edge,
  type EdgeChangeset,
  type InternalNode,
  type Node,
  type NodeChangeset,
  type NodeProps,
} from 'ember-xyflow';

type NoteNode = Node<{ label: string }, 'note'>;

/** A toolbar button that deletes its node through the flow instance. */
class DeleteButton extends Component<{ Args: { id: string } }> {
  flow = useEmberFlow(this);

  delete = () => void this.flow.deleteElements({ nodes: [{ id: this.args.id }] });

  <template>
    <button type="button" style="padding: 2px 8px; border: 1px solid #b1b1b7; border-radius: 4px; background: #fff; color: #222; font-size: 12px" {{on "click" this.delete}}>Delete</button>
  </template>
}

/** NodeResizer and NodeToolbar both find their node through context: no node id needed. */
const NoteNodeComponent: TOC<{ Args: NodeProps<NoteNode> }> = <template>
  <NodeResizer @minWidth={{100}} @minHeight={{50}} @isVisible={{@selected}} />
  <NodeToolbar>
    <DeleteButton @id={{@id}} />
  </NodeToolbar>
  <Handle @type="target" @position={{Position.Left}} />
  <div style="padding: 10px; font-size: 12px">{{@data.label}}</div>
  <Handle @type="source" @position={{Position.Right}} />
</template>;

const nodeTypes = { note: NoteNodeComponent };

const nodeColor = (node: InternalNode) => (node.type === 'note' ? '#f5a524' : '#8a8f98');

export default class PluginsFlow extends Component {
  @tracked nodes: Node[] = [
    { id: 'in', type: 'input', position: { x: 0, y: 40 }, data: { label: 'Input' }, sourcePosition: Position.Right },
    {
      id: 'note',
      type: 'note',
      position: { x: 220, y: 0 },
      data: { label: 'Select me: resize from the edges, delete from the toolbar.' },
      // size the node with width/height (not style.width) so the resizer can change it
      width: 180,
      height: 90,
      style: { background: '#fff7e6', border: '1px solid #f5a524', borderRadius: '6px', color: '#222' },
    },
    { id: 'out', type: 'output', position: { x: 480, y: 40 }, data: { label: 'Output' }, targetPosition: Position.Left },
  ];

  @tracked edges: Edge[] = [
    { id: 'in-note', source: 'in', target: 'note' },
    { id: 'note-out', source: 'note', target: 'out' },
  ];

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));

  <template>
    <EmberFlow
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @nodeTypes={{nodeTypes}}
      @onNodesChange={{this.onNodesChange}}
      @onEdgesChange={{this.onEdgesChange}}
      @fitView={{true}}
    >
      <Background @variant="dots" @gap={{16}} />
      <Controls />
      <MiniMap @pannable={{true}} @zoomable={{true}} @nodeColor={{nodeColor}} @width={{160}} @height={{100}} />
      <Panel @position="top-right">{{this.nodes.length}} nodes, {{this.edges.length}} edges</Panel>
    </EmberFlow>
  </template>
}
