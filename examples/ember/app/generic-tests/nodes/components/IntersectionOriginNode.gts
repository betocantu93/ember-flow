import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { useEmberFlow, type NodeProps } from 'ember-xyflow';

/** Port of upstream IntersectionOriginNode.vue. */
export default class IntersectionOriginNode extends Component<{ Args: NodeProps }> {
  flow = useEmberFlow(this);
  @tracked result = '';

  checkIntersections = () => {
    const { getNode, getInternalNode, getIntersectingNodes, isNodeIntersecting } = this.flow;
    const root = getNode('root')!;
    const area = { x: 55, y: 55, width: 5, height: 5 };

    this.result = JSON.stringify({
      rootObject: isNodeIntersecting(root, area),
      rootId: isNodeIntersecting({ id: root.id }, area),
      explicitTargets: getIntersectingNodes(area, true, [getInternalNode('root')! as never]).map((node) => node.id),
      implicitTargets: getIntersectingNodes(area).map((node) => node.id),
      ownOrigin: isNodeIntersecting(getNode('own-origin')!, { x: 295, y: 295, width: 2, height: 2 }),
      child: isNodeIntersecting(getNode('child')!, { x: 426, y: 426, width: 5, height: 5 }),
    });
  };

  <template>
    <div>
      <button class="nodrag" data-testid="check-intersections" type="button" {{on "click" this.checkIntersections}}>
        Check intersections
      </button>
      <output class="nodrag" data-testid="intersection-result">{{this.result}}</output>
    </div>
  </template>
}
