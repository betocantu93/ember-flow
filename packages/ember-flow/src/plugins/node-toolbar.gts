import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { getNodeToolbarTransform, Position } from '@xyflow/system';
import { consumeNodeId, consumeStore } from '../context.ts';
import type { InternalNode } from '../types.ts';
import { styleString } from '../utils/style.ts';

export interface NodeToolbarSignature {
  Element: HTMLDivElement;
  Args: {
    /** Defaults to the surrounding node. Several ids put one toolbar over all of them. */
    nodeId?: string | string[];
    /** Default: shown while its node is the only selected node. */
    isVisible?: boolean;
    /** Default `top`. */
    position?: Position;
    /** Default 10. */
    offset?: number;
    /** Default `center`. */
    align?: 'center' | 'start' | 'end';
  };
  Blocks: { default: [] };
}

/** A toolbar next to a node that does not scale with the zoom (port of @xyflow/vue's NodeToolbar). */
export default class NodeToolbar extends Component<NodeToolbarSignature> {
  store = consumeStore(this);
  contextNodeId = consumeNodeId(this);

  @cached
  get nodes(): InternalNode[] {
    const ids = Array.isArray(this.args.nodeId) ? this.args.nodeId : [this.args.nodeId || this.contextNodeId || ''];
    const out: InternalNode[] = [];
    for (const id of ids) {
      const node = this.store.nodeLookup.get(id);
      if (node) out.push(node as InternalNode);
    }
    return out;
  }

  get isActive() {
    if (typeof this.args.isVisible === 'boolean') return this.args.isVisible;
    const nodes = this.nodes;
    return nodes.length === 1 && Boolean(nodes[0]!.selected) && this.store.getSelectedNodes().length === 1;
  }

  get target(): Element | null {
    return this.store.domNode?.querySelector('.ember-flow__renderer') ?? null;
  }

  get style() {
    const nodes = this.nodes;
    const rect = this.store.getNodesBounds(nodes);
    const [x, y, zoom] = this.store.transform;
    return styleString({
      position: 'absolute',
      transform: getNodeToolbarTransform(
        rect,
        { x, y, zoom },
        this.args.position ?? Position.Top,
        this.args.offset ?? 10,
        this.args.align ?? 'center',
      ),
      zIndex: Math.max(...nodes.map((node) => (node.internals.z || 1) + 1)),
    });
  }

  get dataId() {
    return this.nodes.map((node) => node.id).join(' ');
  }

  <template>
    {{#if this.target}}
      {{#if this.isActive}}
        {{#if this.nodes.length}}
          {{#in-element this.target insertBefore=null}}
            <div class="ember-flow__node-toolbar" data-id={{this.dataId}} style={{this.style}} ...attributes>
              {{yield}}
            </div>
          {{/in-element}}
        {{/if}}
      {{/if}}
    {{/if}}
  </template>
}
