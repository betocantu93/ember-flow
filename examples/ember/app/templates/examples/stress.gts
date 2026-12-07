import Component from '@glimmer/component';
import type { TOC } from '@ember/component/template-only';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import { on } from '@ember/modifier';
import {
  addEdge,
  Background,
  Controls,
  EmberFlow,
  MiniMap,
  Panel,
  type Connection,
  type Edge,
  type EdgeChangeset,
  type Node,
  type NodeChangeset,
} from 'ember-xyflow';

/** Port of xyflow's Stress example: a grid of nodes chained by edges, controlled. */
function getNodesAndEdges(xElements: number, yElements: number) {
  const nodes: Node[] = [];
  const edges: Edge[] = [];
  let nodeId = 1;
  let recentNodeId: number | null = null;
  for (let y = 0; y < yElements; y++) {
    for (let x = 0; x < xElements; x++) {
      nodes.push({
        id: String(nodeId),
        style: { width: 50, height: 30, fontSize: 11 },
        data: { label: `Node ${nodeId}` },
        position: { x: x * 100, y: y * 50 },
      });
      if (recentNodeId) edges.push({ id: `${x}-${y}`, source: String(recentNodeId), target: String(nodeId) });
      recentNodeId = nodeId;
      nodeId++;
    }
  }
  return { nodes, edges };
}

const size = () => {
  const n = Number(new URLSearchParams(location.search).get('n'));
  return Number.isFinite(n) && n > 0 ? n : 25;
};

const style = htmlSafe('height: 100vh');

/** `?plain`: nodes render only their label (no handles), to measure what the wrapper alone costs. */
const PlainNode: TOC<{ Args: { data: { label?: string } } }> = <template>{{@data.label}}</template>;
const plainNodeTypes = new URLSearchParams(location.search).has('plain') ? { default: PlainNode } : undefined;

export default class StressExample extends Component {
  initial = getNodesAndEdges(size(), size());
  @tracked nodes: Node[] = this.initial.nodes;
  @tracked edges: Edge[] = new URLSearchParams(location.search).has('noedges') ? [] : this.initial.edges;
  visibleOnly = new URLSearchParams(location.search).has('visible');
  /** Upstream's Stress example has Background + Controls; `?minimap` adds one, `?bare` drops them all. */
  bare = new URLSearchParams(location.search).has('bare');
  minimap = new URLSearchParams(location.search).has('minimap');

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));
  onConnect = (connection: Connection) => (this.edges = addEdge(connection, this.edges));

  shuffle = () => {
    this.nodes = this.nodes.map((node) => ({
      ...node,
      position: { x: Math.random() * size() * 100, y: Math.random() * size() * 50 },
    }));
  };

  <template>
    <div style={{style}}>
      <EmberFlow
        @nodes={{this.nodes}}
        @edges={{this.edges}}
        @onNodesChange={{this.onNodesChange}}
        @onEdgesChange={{this.onEdgesChange}}
        @onConnect={{this.onConnect}}
        @nodeTypes={{plainNodeTypes}}
        @onlyRenderVisibleElements={{this.visibleOnly}}
        @minZoom={{0.1}}
        @fitView={{true}}
      >
        {{#unless this.bare}}
          <Background />
          <Controls />
          {{#if this.minimap}}<MiniMap />{{/if}}
        {{/unless}}
        <Panel @position="top-right">
          <button type="button" {{on "click" this.shuffle}}>Shuffle positions</button>
          <span data-test-count>{{this.nodes.length}} nodes, {{this.edges.length}} edges</span>
        </Panel>
      </EmberFlow>
    </div>
  </template>
}
