import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import {
  addEdge,
  Background,
  Controls,
  EmberFlow,
  MiniMap,
  Panel,
  Position,
  type ColorMode,
  type Connection,
  type Edge,
  type EdgeChangeset,
  type Node,
  type NodeChangeset,
} from 'ember-xyflow';

const nodeDefaults = { sourcePosition: Position.Right, targetPosition: Position.Left };

/** Port of upstream examples/vue ColorMode/ColorModeExample.vue. */
export default class ColorModeExample extends Component {
  @tracked nodes: Node[] = [
    { id: 'A', type: 'input', position: { x: 0, y: 150 }, data: { label: 'A' }, ...nodeDefaults },
    { id: 'B', position: { x: 250, y: 0 }, data: { label: 'B' }, ...nodeDefaults },
    { id: 'C', position: { x: 250, y: 150 }, data: { label: 'C' }, ...nodeDefaults },
    { id: 'D', position: { x: 250, y: 300 }, data: { label: 'D' }, ...nodeDefaults },
  ];
  @tracked edges: Edge[] = [
    { id: 'A-B', source: 'A', target: 'B' },
    { id: 'A-C', source: 'A', target: 'C' },
    { id: 'A-D', source: 'A', target: 'D' },
  ];
  @tracked forceColorMode: ColorMode | undefined = undefined;

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));
  onConnect = (connection: Connection) => (this.edges = addEdge(connection, this.edges));

  onPageThemeChange = (event: Event) => {
    const value = (event.target as HTMLSelectElement).value;
    if (value === 'system') document.documentElement.removeAttribute('data-theme');
    else document.documentElement.setAttribute('data-theme', value);
  };

  onForceColorModeChange = (event: Event) => {
    const value = (event.target as HTMLSelectElement).value;
    this.forceColorMode = value === 'none' ? undefined : (value as ColorMode);
  };

  <template>
    <div class="color-mode-flow">
      <EmberFlow
        @nodes={{this.nodes}}
        @edges={{this.edges}}
        @forceColorMode={{this.forceColorMode}}
        @fitView={{true}}
        @onNodesChange={{this.onNodesChange}}
        @onEdgesChange={{this.onEdgesChange}}
        @onConnect={{this.onConnect}}
      >
        <MiniMap />
        <Background />
        <Controls />
        <Panel @position="top-right">
          <label>
            Page theme (html data-theme)
            <select data-testid="colormode-select" {{on "change" this.onPageThemeChange}}>
              <option value="system">system</option>
              <option value="light">light</option>
              <option value="dark">dark</option>
            </select>
          </label>
          <label>
            Force color mode (flow only)
            <select data-testid="force-colormode-select" {{on "change" this.onForceColorModeChange}}>
              <option value="none">none</option>
              <option value="light">light</option>
              <option value="dark">dark</option>
            </select>
          </label>
        </Panel>
      </EmberFlow>
    </div>
  </template>
}
