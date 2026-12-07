import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { Background, Controls, EmberFlow, MiniMap, Panel, type Edge, type EdgeChangeset, type Node, type NodeChangeset } from 'ember-xyflow';

/** xyflow's Stress example: an n x n grid of nodes, each row chained by edges. */
function grid(n: number) {
  const nodes: Node[] = [];
  const edges: Edge[] = [];
  for (let y = 0; y < n; y++) {
    for (let x = 0; x < n; x++) {
      const id = `${x}-${y}`;
      nodes.push({ id, position: { x: x * 100, y: y * 60 }, data: { label: `${x + 1}·${y + 1}` }, style: { width: 60, height: 30, fontSize: 11, padding: 6 } });
      if (x > 0) edges.push({ id: `e${id}`, source: `${x - 1}-${y}`, target: id });
    }
  }
  return { nodes, edges };
}

const SIZES = [10, 20, 32];

/** Controlled: every drag goes through @onNodesChange, as it would in an app. */
export default class Stress extends Component {
  sizes = SIZES;
  @tracked size = 32;
  @tracked nodes: Node[] = grid(32).nodes;
  @tracked edges: Edge[] = grid(32).edges;

  resize = (n: number) => {
    const next = grid(n);
    this.size = n;
    this.nodes = next.nodes;
    this.edges = next.edges;
  };

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));

  <template>
    <EmberFlow
      class="wf-flow"
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @onNodesChange={{this.onNodesChange}}
      @onEdgesChange={{this.onEdgesChange}}
      @fitView={{true}}
      @minZoom={{0.05}}
    >
      <Background @gap={{18}} />
      <Controls />
      <MiniMap />
      <Panel @position="top-left" class="stress-panel">
        {{#each this.sizes as |n|}}
          <button type="button" class="stress-panel__size {{if (eq n this.size) 'is-active'}}" {{on "click" (fn this.resize n)}}>
            {{mul n n}} nodes
          </button>
        {{/each}}
      </Panel>
    </EmberFlow>
  </template>
}

const eq = (a: unknown, b: unknown) => a === b;
const mul = (a: number, b: number) => (a * b).toLocaleString();
