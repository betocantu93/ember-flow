import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import {
  addEdge,
  Background,
  Controls,
  EmberFlow,
  MiniMap,
  Panel,
  type Connection, type Edge, type EdgeChangeset, type Node, type NodeChangeset } from 'ember-xyflow';
import type { FlowConfig } from './types.ts';

/**
 * Port of upstream's generic-tests Flow.vue. Controlled mode, so the change pipeline is what the
 * vendored specs exercise. Fixed id "1" so marker ids are deterministic (`1__type=arrow`).
 */
export default class Flow extends Component<{ Args: { config: FlowConfig } }> {
  @tracked nodes: Node[];
  @tracked edges: Edge[];

  constructor(owner: unknown, args: { config: FlowConfig }) {
    super(owner as never, args);
    this.nodes = [...(args.config.flowProps?.nodes ?? [])];
    this.edges = [...(args.config.flowProps?.edges ?? [])];
  }

  get options() {
    const { nodes: _nodes, edges: _edges, ...rest } = this.args.config.flowProps ?? { nodes: [], edges: [] };
    return rest;
  }

  onNodesChange = (changes: NodeChangeset<Node>) => {
    this.nodes = changes.applyTo(this.nodes);
  };

  onEdgesChange = (changes: EdgeChangeset<Edge>) => {
    this.edges = changes.applyTo(this.edges);
  };

  onConnect = (connection: Connection) => {
    this.edges = addEdge(connection, this.edges);
  };

  <template>
    <div class="generic-test-flow">
      <EmberFlow
        @id="1"
        @nodes={{this.nodes}}
        @edges={{this.edges}}
        @onNodesChange={{this.onNodesChange}}
        @onEdgesChange={{this.onEdgesChange}}
        @onConnect={{this.onConnect}}
        @options={{this.options}}
      >
        {{! like upstream's Flow.vue: plugins render when the config has props for them }}
        {{#if @config.controlsProps}}<Controls />{{/if}}
        {{#if @config.panelProps}}<Panel />{{/if}}
        {{#if @config.minimapProps}}<MiniMap />{{/if}}
        {{#if @config.backgroundProps}}<Background />{{/if}}
      </EmberFlow>
    </div>
  </template>
}
