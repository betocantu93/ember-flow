import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import type { TOC } from '@ember/component/template-only';
import {
  Background,
  BaseEdge,
  Controls,
  EdgeToolbar,
  EmberFlow,
  getBezierPath,
  Handle,
  MiniMap,
  NodeResizer,
  NodeToolbar,
  Panel,
  Position,
  ViewportPortal,
  type Edge,
  type EdgeChangeset,
  type EdgeProps,
  type Node,
  type NodeChangeset,
  type NodeProps,
} from 'ember-xyflow';

const ResizableNode: TOC<{ Args: NodeProps<Node<{ label: string }>> }> = <template>
  <NodeResizer @minWidth={{60}} @minHeight={{40}} @isVisible={{@selected}} />
  <NodeToolbar><button type="button">toolbar for {{@data.label}}</button></NodeToolbar>
  <Handle @type="target" @position={{Position.Top}} />
  <div class="resizable-label">{{@data.label}}</div>
  <Handle @type="source" @position={{Position.Bottom}} />
</template>;

class ToolbarEdge extends Component<{ Args: EdgeProps }> {
  get path() {
    return getBezierPath({
      sourceX: this.args.sourceX,
      sourceY: this.args.sourceY,
      targetX: this.args.targetX,
      targetY: this.args.targetY,
      sourcePosition: this.args.sourcePosition,
      targetPosition: this.args.targetPosition,
    });
  }

  <template>
    <BaseEdge @id={{@id}} @path={{this.path.[0]}} @markerEnd={{@markerEnd}} @style={{@style}} />
    <EdgeToolbar @edgeId={{@id}} @x={{this.path.[1]}} @y={{this.path.[2]}}>
      <button type="button" data-testid="edge-toolbar-button">edge toolbar</button>
    </EdgeToolbar>
  </template>
}

const portalStyle = htmlSafe('position: absolute; transform: translate(0px, -60px); font-size: 12px');
const nodeTypes = { resizable: ResizableNode };
const edgeTypes = { toolbar: ToolbarEdge };

/** NodeResizer, NodeToolbar, EdgeToolbar, ViewportPortal, MiniMap, Controls, Background and Panel together. */
export default class PluginsExample extends Component {
  @tracked nodes: Node[] = [
    { id: 'r', type: 'resizable', position: { x: 0, y: 0 }, data: { label: 'Resize me' }, width: 160, height: 80, style: { border: '1px solid #777', background: '#fff' } },
    { id: 'b', position: { x: 0, y: 220 }, data: { label: 'B' } },
  ];
  @tracked edges: Edge[] = [{ id: 'r-b', source: 'r', target: 'b', type: 'toolbar' }];

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));

  <template>
    <div class="color-mode-flow">
      <EmberFlow
        @nodes={{this.nodes}}
        @edges={{this.edges}}
        @nodeTypes={{nodeTypes}}
        @edgeTypes={{edgeTypes}}
        @fitView={{true}}
        @onNodesChange={{this.onNodesChange}}
        @onEdgesChange={{this.onEdgesChange}}
      >
        <Background @variant="cross" />
        <Controls />
        <MiniMap @pannable={{true}} @zoomable={{true}} />
        <Panel @position="top-center">Select the node to resize it; select the edge for its toolbar.</Panel>
        <ViewportPortal>
          <div style={{portalStyle}} data-testid="viewport-portal">in the viewport at (0, -60)</div>
        </ViewportPortal>
      </EmberFlow>
    </div>
  </template>
}
