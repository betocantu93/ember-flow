import Component from '@glimmer/component';
import { getEdgeToolbarTransform } from '@xyflow/system';
import { consumeStore } from '../context.ts';
import EdgeLabelRenderer from '../edges/edge-label-renderer.gts';
import { styleString } from '../utils/style.ts';

export interface EdgeToolbarSignature {
  Element: HTMLDivElement;
  Args: {
    edgeId: string;
    /** Anchor in flow coordinates, usually the edge's `labelX`/`labelY`. */
    x: number;
    y: number;
    /** Default: shown while the edge is selected. */
    isVisible?: boolean;
    alignX?: 'left' | 'center' | 'right';
    alignY?: 'top' | 'center' | 'bottom';
  };
  Blocks: { default: [] };
}

/** A toolbar on an edge that does not scale with the zoom (port of @xyflow/vue's EdgeToolbar). */
export default class EdgeToolbar extends Component<EdgeToolbarSignature> {
  store = consumeStore(this);

  get edge() {
    return this.store.edgeLookup.get(this.args.edgeId);
  }

  get isActive() {
    return typeof this.args.isVisible === 'boolean' ? this.args.isVisible : Boolean(this.edge?.selected);
  }

  get style() {
    return styleString({
      position: 'absolute',
      transform: getEdgeToolbarTransform(
        this.args.x,
        this.args.y,
        this.store.transform[2],
        this.args.alignX ?? 'center',
        this.args.alignY ?? 'center',
      ),
      zIndex: (this.edge?.zIndex ?? 0) + 1,
      pointerEvents: 'all',
      transformOrigin: '0 0',
    });
  }

  <template>
    {{#if this.isActive}}
      <EdgeLabelRenderer>
        <div class="ember-flow__edge-toolbar" data-id={{if this.edge this.edge.id ""}} style={{this.style}} ...attributes>
          {{yield}}
        </div>
      </EdgeLabelRenderer>
    {{/if}}
  </template>
}
