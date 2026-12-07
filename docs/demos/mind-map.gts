import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import {
  Background,
  EmberFlow,
  Handle,
  Panel,
  Position,
  useEmberFlow,
  type Connection,
  type Edge,
  type FinalConnectionState,
  type FlowStore,
  type Node,
  type NodeProps,
} from 'ember-xyflow';

type IdeaNode = Node<{ label: string; root?: boolean }, 'idea'>;

/** An editable idea. The whole card drags; the input is `nodrag` so typing and selecting text work. */
class Idea extends Component<{ Args: NodeProps<IdeaNode> }> {
  flow = useEmberFlow(this);
  onInput = (event: Event) => {
    this.flow.updateNodeData(this.args.id, { label: (event.target as HTMLInputElement).value });
  };
  <template>
    <Handle @type="target" @position={{Position.Top}} />
    <div class="mind-node {{if @data.root 'mind-node--root'}}">
      <input class="nodrag mind-node__input" value={{@data.label}} aria-label="Idea" {{on "input" this.onInput}} />
    </div>
    <Handle @type="source" @position={{Position.Bottom}} />
  </template>
}

const nodeTypes = { idea: Idea };

const nodes: IdeaNode[] = [
  { id: 'root', type: 'idea', position: { x: 0, y: 0 }, origin: [0.5, 0.5], data: { label: 'Ember Flow', root: true } },
  { id: 'a', type: 'idea', position: { x: -200, y: 120 }, origin: [0.5, 0.5], data: { label: 'Custom nodes' } },
  { id: 'b', type: 'idea', position: { x: 0, y: 140 }, origin: [0.5, 0.5], data: { label: 'Hooks' } },
  { id: 'c', type: 'idea', position: { x: 200, y: 120 }, origin: [0.5, 0.5], data: { label: 'Plugins' } },
];

const edges: Edge[] = [
  { id: 'root-a', source: 'root', target: 'a' },
  { id: 'root-b', source: 'root', target: 'b' },
  { id: 'root-c', source: 'root', target: 'c' },
];

const defaultEdgeOptions = { type: 'simplebezier' };
const fitViewOptions = { padding: '20%', maxZoom: 1.2 };

/**
 * Drag from a node's bottom handle and let go on empty canvas: a new idea appears there, already
 * connected. `@onConnectEnd` reports where the connection ended and whether it hit a handle.
 */
export default class MindMap extends Component {
  flow?: FlowStore;
  nextId = 1;

  onInit = (flow: FlowStore) => (this.flow = flow);

  onConnect = (connection: Connection) => this.flow?.addEdges({ ...connection, id: `${connection.source}-${connection.target}` });

  onConnectEnd = ({ event, connectionState }: { event?: MouseEvent | TouchEvent; connectionState: FinalConnectionState }) => {
    if (!this.flow || !event || connectionState.isValid || !connectionState.fromNode) return;
    const point = 'changedTouches' in event ? event.changedTouches[0]! : event;
    const id = `idea-${this.nextId++}`;
    this.flow.addNodes({
      id,
      type: 'idea',
      position: this.flow.screenToFlowPosition({ x: point.clientX, y: point.clientY }),
      origin: [0.5, 0],
      data: { label: 'New idea' },
    });
    this.flow.addEdges({ id: `${connectionState.fromNode.id}-${id}`, source: connectionState.fromNode.id, target: id });
  };

  <template>
    <EmberFlow
      class="wf-flow"
      @nodes={{nodes}}
      @edges={{edges}}
      @nodeTypes={{nodeTypes}}
      @defaultEdgeOptions={{defaultEdgeOptions}}
      @onInit={{this.onInit}}
      @onConnect={{this.onConnect}}
      @onConnectEnd={{this.onConnectEnd}}
      @fitView={{true}}
      @fitViewOptions={{fitViewOptions}}
    >
      <Background @gap={{18}} />
      <Panel @position="top-left" class="mind-hint">Drag from a bottom handle into empty space</Panel>
    </EmberFlow>
  </template>
}
