import Component from '@glimmer/component';
import { consumeEdgeId, consumeNodeId, consumeStore } from '../context.ts';
import type { FlowStore } from '../store/flow-store.ts';
import type { Edge, Node } from '../types.ts';

export interface FlowContextSignature<NodeType extends Node = Node, EdgeType extends Edge = Edge> {
  Blocks: {
    default: [
      context: {
        /** The flow instance, as `useEmberFlow` returns it. Read fields in the template; they are tracked. */
        flow: FlowStore<NodeType, EdgeType>;
        /** The node this is rendered in, if any. */
        nodeId: string | undefined;
        /** The edge this is rendered in, if any. */
        edgeId: string | undefined;
      },
    ];
  };
}

/**
 * The hooks for template-only components: yields the flow and the surrounding node / edge id.
 *
 * ```gjs
 * const Counter = <template>
 *   <FlowContext as |ctx|>{{ctx.flow.nodes.length}} nodes</FlowContext>
 * </template>;
 * ```
 */
export default class FlowContext<NodeType extends Node = Node, EdgeType extends Edge = Edge> extends Component<
  FlowContextSignature<NodeType, EdgeType>
> {
  context = {
    flow: consumeStore(this) as unknown as FlowStore<NodeType, EdgeType>,
    nodeId: consumeNodeId(this),
    edgeId: consumeEdgeId(this),
  };

  <template>{{yield this.context}}</template>
}
