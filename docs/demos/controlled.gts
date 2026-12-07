import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn, hash } from '@ember/helper';
import { applyNodeChanges, EmberFlow, type Edge, type Node, type NodeChangeset } from 'ember-xyflow';

const initialNodes: Node[] = [
  { id: '1', type: 'input', position: { x: 0, y: 0 }, data: { label: 'Start' } },
  { id: '2', position: { x: 0, y: 100 }, data: { label: 'Step' } },
];

export default class ControlledFlow extends Component {
  @tracked nodes: Node[] = initialNodes;
  @tracked edges: Edge[] = [{ id: 'e1-2', source: '1', target: '2' }];
  @tracked lastChanges = 'no changes yet';

  // Controlled: the flow proposes changes (here: measured dimensions), we decide what to keep.
  onNodesChange = (changes: NodeChangeset<Node>) => {
    this.lastChanges = changes
      .toArray()
      .map((change) => `${change.type}(${'id' in change ? change.id : ''})`)
      .join(', ');
    this.nodes = applyNodeChanges(this.nodes, changes);
  };

  addNode = () => {
    const last = this.nodes[this.nodes.length - 1]!;
    const id = String(this.nodes.length + 1);
    // Nodes are immutable data: a change is a new array (and new objects).
    this.nodes = [
      ...this.nodes,
      { id, position: { x: last.position.x, y: last.position.y + 100 }, data: { label: `Step ${id}` } },
    ];
    this.edges = [...this.edges, { id: `e${last.id}-${id}`, source: last.id, target: id }];
  };

  reset = () => {
    this.nodes = initialNodes;
    this.edges = [{ id: 'e1-2', source: '1', target: '2' }];
  };

  <template>
    <EmberFlow
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @onNodesChange={{this.onNodesChange}}
      @fitView={{true}}
      as |flow|
    >
      <div class="demo-toolbar">
        <button type="button" {{on "click" this.addNode}}>Add node</button>
        <button type="button" {{on "click" this.reset}}>Reset</button>
        <button type="button" {{on "click" (fn flow.fitView (hash duration=300))}}>Fit view</button>
        <button type="button" {{on "click" (fn flow.zoomIn (hash duration=200))}}>Zoom in</button>
        <button type="button" {{on "click" (fn flow.zoomOut (hash duration=200))}}>Zoom out</button>
      </div>
      <div class="demo-log">{{this.nodes.length}} nodes · last onNodesChange: {{this.lastChanges}}</div>
    </EmberFlow>
  </template>
}
