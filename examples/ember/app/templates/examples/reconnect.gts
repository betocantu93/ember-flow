import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import {
  addEdge,
  EmberFlow,
  reconnectEdge,
  type Connection,
  type Edge,
  type EdgeChangeset,
  type Node,
  type NodeChangeset,
} from 'ember-xyflow';

const style = htmlSafe('height: 500px');

/** Drag either end of an edge onto another handle to reconnect it; drop on the pane to delete it. */
export default class ReconnectExample extends Component {
  @tracked nodes: Node[] = [
    { id: 'a', type: 'input', position: { x: 0, y: 0 }, data: { label: 'A' } },
    { id: 'b', position: { x: -120, y: 150 }, data: { label: 'B' } },
    { id: 'c', position: { x: 120, y: 150 }, data: { label: 'C' } },
  ];
  @tracked edges: Edge[] = [{ id: 'a-b', source: 'a', target: 'b' }];
  @tracked log = '';
  #reconnected = true;

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));
  onConnect = (connection: Connection) => (this.edges = addEdge(connection, this.edges));

  onReconnectStart = () => (this.#reconnected = false);

  onReconnect = ({ edge, connection }: { edge: Edge; connection: Connection }) => {
    this.#reconnected = true;
    this.edges = reconnectEdge(edge, connection, this.edges);
    this.log = `reconnected ${connection.source} -> ${connection.target}`;
  };

  onReconnectEnd = ({ edge }: { edge: Edge }) => {
    if (this.#reconnected) return;
    this.edges = this.edges.filter((e) => e.id !== edge.id);
    this.log = `removed ${edge.id}`;
  };

  <template>
    <p data-testid="reconnect-log">{{this.log}}</p>
    <div style={{style}}>
      <EmberFlow
        @nodes={{this.nodes}}
        @edges={{this.edges}}
        @fitView={{true}}
        @onNodesChange={{this.onNodesChange}}
        @onEdgesChange={{this.onEdgesChange}}
        @onConnect={{this.onConnect}}
        @onReconnectStart={{this.onReconnectStart}}
        @onReconnect={{this.onReconnect}}
        @onReconnectEnd={{this.onReconnectEnd}}
      />
    </div>
  </template>
}
