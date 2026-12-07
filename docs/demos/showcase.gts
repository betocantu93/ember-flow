import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { registerDestructor } from '@ember/destroyable';
import { Background, Controls, EmberFlow, MarkerType, Panel, type Edge, type FlowStore } from 'ember-xyflow';
import { stepNodeTypes, type StepData, type StepNode } from './lib/workflow-node.gts';

const step = (id: string, x: number, y: number, data: StepData): StepNode => ({
  id,
  type: 'step',
  position: { x, y },
  data: { ...data, status: 'idle' },
});

const nodes: StepNode[] = [
  step('signup', 0, 90, { title: 'New signup', subtitle: 'Webhook', kind: 'trigger', icon: 'zap' }),
  step('validate', 250, 10, { title: 'Validate', subtitle: 'Email and plan', kind: 'logic', icon: 'shield' }),
  step('enrich', 250, 170, { title: 'Enrich', subtitle: 'Company lookup', kind: 'action', icon: 'sparkles' }),
  step('welcome', 500, 10, { title: 'Send welcome', subtitle: 'Send template', kind: 'action', icon: 'mail' }),
  step('crm', 500, 170, { title: 'Save to CRM', subtitle: 'Upsert contact', kind: 'data', icon: 'database' }),
];

const edges: Edge[] = [
  { id: 'signup-validate', source: 'signup', target: 'validate' },
  { id: 'signup-enrich', source: 'signup', target: 'enrich' },
  { id: 'validate-welcome', source: 'validate', target: 'welcome' },
  { id: 'enrich-crm', source: 'enrich', target: 'crm' },
  { id: 'validate-crm', source: 'validate', target: 'crm' },
];

const defaultEdgeOptions = { type: 'smoothstep', markerEnd: { type: MarkerType.ArrowClosed } };
const fitViewOptions = { padding: '6%' };

/** Steps that run together, in order. */
const STAGES = [['signup'], ['validate', 'enrich'], ['welcome', 'crm']];
const STEP_MS = 650;

/**
 * The home page demo: a small workflow that "runs". Nodes and edges are managed by the flow
 * (no @onNodesChange), so the run updates them through the store: updateNodeData, updateEdge.
 */
export default class Showcase extends Component {
  @tracked running = false;
  flow?: FlowStore;
  #timers: ReturnType<typeof setTimeout>[] = [];

  constructor(owner: unknown, args: object) {
    super(owner, args);
    registerDestructor(this, () => this.#timers.forEach(clearTimeout));
  }

  onInit = (flow: FlowStore) => {
    this.flow = flow;
    this.#later(() => this.run(), 700);
  };

  #later(fn: () => void, ms: number) {
    this.#timers.push(setTimeout(fn, ms));
  }

  #setStage(index: number, status: StepData['status']) {
    const flow = this.flow!;
    for (const id of STAGES[index] ?? []) {
      flow.updateNodeData(id, { status });
      for (const edge of flow.getEdges()) {
        if (edge.source === id) flow.updateEdge(edge.id, { animated: status === 'running' || status === 'done' });
      }
    }
  }

  run = () => {
    if (!this.flow || this.running) return;
    this.running = true;
    for (const node of this.flow.getNodes()) this.flow.updateNodeData(node.id, { status: 'idle' });
    for (const edge of this.flow.getEdges()) this.flow.updateEdge(edge.id, { animated: false });
    STAGES.forEach((_, index) => {
      this.#later(() => this.#setStage(index, 'running'), index * STEP_MS);
      this.#later(() => this.#setStage(index, 'done'), index * STEP_MS + STEP_MS * 0.9);
    });
    this.#later(() => (this.running = false), STAGES.length * STEP_MS);
  };

  <template>
    <EmberFlow
      class="wf-flow"
      @nodes={{nodes}}
      @edges={{edges}}
      @nodeTypes={{stepNodeTypes}}
      @defaultEdgeOptions={{defaultEdgeOptions}}
      @onInit={{this.onInit}}
      @fitView={{true}}
      @fitViewOptions={{fitViewOptions}}
      @zoomOnScroll={{false}}
      @preventScrolling={{false}}
    >
      <Background @gap={{18}} />
      <Controls @showInteractive={{false}} />
      <Panel @position="top-right">
        <button type="button" class="wf-button" disabled={{this.running}} {{on "click" this.run}}>
          {{if this.running "Running…" "▶ Run"}}
        </button>
      </Panel>
    </EmberFlow>
  </template>
}
