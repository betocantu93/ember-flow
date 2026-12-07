import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { fn, get } from '@ember/helper';
import {
  Background,
  Controls,
  EmberFlow,
  MarkerType,
  MiniMap,
  Panel,
  type Connection,
  type Edge,
  type FlowStore,
} from 'ember-xyflow';
import { ICONS, STEP_TEMPLATES, stepNodeTypes, type StepData, type StepNode } from './lib/workflow-node.gts';

const DRAG_TYPE = 'application/x-ember-flow-step';

const initialNodes: StepNode[] = [
  { id: '1', type: 'step', position: { x: 0, y: 80 }, data: STEP_TEMPLATES[0]! },
  { id: '2', type: 'step', position: { x: 280, y: 80 }, data: STEP_TEMPLATES[2]! },
  { id: '3', type: 'step', position: { x: 560, y: 0 }, data: STEP_TEMPLATES[5]! },
  { id: '4', type: 'step', position: { x: 560, y: 160 }, data: STEP_TEMPLATES[6]! },
];

const initialEdges: Edge[] = [
  { id: '1-2', source: '1', target: '2' },
  { id: '2-3', source: '2', target: '3' },
  { id: '2-4', source: '2', target: '4' },
];

const defaultEdgeOptions = { type: 'smoothstep', markerEnd: { type: MarkerType.ArrowClosed } };
const fitViewOptions = { padding: '12%' };
const nodeColor = (node: StepNode) =>
  ({ trigger: '#f59e0b', action: '#6366f1', logic: '#0ea5e9', data: '#10b981' })[node.data.kind];

/**
 * Drag a step from the palette onto the canvas, connect handles, select and press Backspace to
 * delete. The flow manages its own nodes and edges; the palette adds to them through the store.
 */
export default class WorkflowEditor extends Component {
  templates = STEP_TEMPLATES;
  icons = ICONS;
  flow?: FlowStore;
  nextId = 5;

  onInit = (flow: FlowStore) => (this.flow = flow);

  onConnect = (connection: Connection) => {
    this.flow?.addEdges({ ...connection, id: `${connection.source}-${connection.target}-${this.nextId++}` });
  };

  onDragStart = (index: number, event: DragEvent) => {
    event.dataTransfer?.setData(DRAG_TYPE, String(index));
    if (event.dataTransfer) event.dataTransfer.effectAllowed = 'move';
  };

  onDragOver = (event: DragEvent) => {
    if (!event.dataTransfer?.types.includes(DRAG_TYPE)) return;
    event.preventDefault();
    event.dataTransfer.dropEffect = 'move';
  };

  onDrop = (event: DragEvent) => {
    const index = event.dataTransfer?.getData(DRAG_TYPE);
    const template = index ? STEP_TEMPLATES[Number(index)] : undefined;
    if (!template || !this.flow) return;
    event.preventDefault();
    // screen pixels -> flow coordinates (pan and zoom included); center the card on the pointer
    const position = this.flow.screenToFlowPosition({ x: event.clientX, y: event.clientY });
    this.add(template, { x: position.x - 105, y: position.y - 28 });
  };

  /** Keyboard / click alternative to dragging: drop the step in the middle of the view. */
  addToCenter = (template: StepData) => {
    if (!this.flow) return;
    const { width, height } = this.flow;
    const box = this.flow.domNode?.getBoundingClientRect();
    const position = this.flow.screenToFlowPosition({ x: (box?.left ?? 0) + width / 2, y: (box?.top ?? 0) + height / 2 });
    this.add(template, { x: position.x - 105 + (this.nextId % 4) * 12, y: position.y - 28 + (this.nextId % 4) * 12 });
  };

  add(template: StepData, position: { x: number; y: number }) {
    this.flow!.addNodes({ id: String(this.nextId++), type: 'step', position, data: { ...template } });
  }

  <template>
    <div class="wf-editor">
      <aside class="wf-palette" aria-label="Steps">
        <p class="wf-palette__hint">Drag onto the canvas</p>
        {{#each this.templates as |template index|}}
          <button
            type="button"
            class="wf-palette__item wf-step--{{template.kind}}"
            draggable="true"
            title="Drag onto the canvas, or click to add"
            {{on "dragstart" (fn this.onDragStart index)}}
            {{on "click" (fn this.addToCenter template)}}
          >
            {{#let (get this.icons template.icon) as |Icon|}}
              <span class="wf-step__icon"><Icon class="wf-icon" /></span>
            {{/let}}
            {{template.title}}
          </button>
        {{/each}}
      </aside>
      <div class="wf-canvas" role="presentation" {{on "dragover" this.onDragOver}} {{on "drop" this.onDrop}}>
        <EmberFlow
          class="wf-flow"
          @nodes={{initialNodes}}
          @edges={{initialEdges}}
          @nodeTypes={{stepNodeTypes}}
          @defaultEdgeOptions={{defaultEdgeOptions}}
          @onInit={{this.onInit}}
          @onConnect={{this.onConnect}}
          @fitView={{true}}
          @fitViewOptions={{fitViewOptions}}
          as |flow|
        >
          <Background @gap={{18}} />
          <Controls />
          <MiniMap @nodeColor={{nodeColor}} @pannable={{true}} @zoomable={{true}} />
          <Panel @position="top-right" class="wf-counter">{{flow.nodes.length}} steps</Panel>
        </EmberFlow>
      </div>
    </div>
  </template>
}
