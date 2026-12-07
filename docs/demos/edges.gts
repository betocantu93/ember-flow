import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import {
  BaseEdge,
  EdgeLabelRenderer,
  EmberFlow,
  getBezierPath,
  MarkerType,
  Position,
  useEmberFlow,
  type Edge,
  type EdgeChangeset,
  type EdgeProps,
  type Node,
  type NodeChangeset,
} from 'ember-xyflow';

const buttonLook =
  'width: 20px; height: 20px; border: 1px solid #b1b1b7; border-radius: 50%; background: #fff; color: #222; font-size: 12px; line-height: 1; cursor: pointer';

/** A custom edge: compute a path, draw it with BaseEdge, put HTML on it with EdgeLabelRenderer. */
class ButtonEdge extends Component<{ Args: EdgeProps }> {
  flow = useEmberFlow(this);

  get path() {
    const { sourceX, sourceY, targetX, targetY, sourcePosition, targetPosition } = this.args;
    return getBezierPath({ sourceX, sourceY, targetX, targetY, sourcePosition, targetPosition });
  }

  get labelStyle() {
    const [, labelX, labelY] = this.path;
    return htmlSafe(
      `position: absolute; transform: translate(-50%, -50%) translate(${labelX}px, ${labelY}px); pointer-events: all; ${buttonLook}`,
    );
  }

  remove = () => void this.flow.deleteElements({ edges: [{ id: this.args.id }] });

  <template>
    <BaseEdge @id={{@id}} @path={{this.path.[0]}} @markerEnd={{@markerEnd}} @style={{@style}} />
    <EdgeLabelRenderer>
      <button type="button" class="nodrag nopan" style={{this.labelStyle}} {{on "click" this.remove}}>×</button>
    </EdgeLabelRenderer>
  </template>
}

const edgeTypes = { button: ButtonEdge };

const right = { sourcePosition: Position.Right, targetPosition: Position.Left };
const row = (id: string, y: number, label: string): Node[] => [
  { id: `${id}-s`, position: { x: 0, y }, data: { label }, ...right },
  { id: `${id}-t`, position: { x: 320, y: y + 30 }, data: { label: 'Target' }, ...right },
];

export default class EdgesFlow extends Component {
  @tracked nodes: Node[] = [
    ...row('a', 0, 'default'),
    ...row('b', 90, 'smoothstep'),
    ...row('c', 180, 'step'),
    ...row('d', 270, 'button (custom)'),
  ];

  @tracked edges: Edge[] = [
    { id: 'a', source: 'a-s', target: 'a-t', label: 'label', markerEnd: MarkerType.ArrowClosed },
    {
      id: 'b',
      source: 'b-s',
      target: 'b-t',
      type: 'smoothstep',
      animated: true,
      label: 'animated',
      labelBgPadding: [6, 3],
      labelBgBorderRadius: 4,
      labelBgStyle: { fill: '#fff7e6' },
      markerEnd: { type: MarkerType.Arrow, color: '#f5a524' },
      style: { stroke: '#f5a524' },
    },
    {
      id: 'c',
      source: 'c-s',
      target: 'c-t',
      type: 'step',
      markerStart: MarkerType.ArrowClosed,
      markerEnd: MarkerType.ArrowClosed,
    },
    { id: 'd', source: 'd-s', target: 'd-t', type: 'button', markerEnd: MarkerType.ArrowClosed },
  ];

  onNodesChange = (changes: NodeChangeset<Node>) => (this.nodes = changes.applyTo(this.nodes));
  onEdgesChange = (changes: EdgeChangeset<Edge>) => (this.edges = changes.applyTo(this.edges));

  <template>
    <EmberFlow
      @nodes={{this.nodes}}
      @edges={{this.edges}}
      @edgeTypes={{edgeTypes}}
      @onNodesChange={{this.onNodesChange}}
      @onEdgesChange={{this.onEdgesChange}}
      @fitView={{true}}
    />
  </template>
}
