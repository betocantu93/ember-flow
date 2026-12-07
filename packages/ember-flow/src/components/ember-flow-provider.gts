import Component from '@glimmer/component';
import { associateDestroyableChild, registerDestructor } from '@ember/destroyable';
import { provide, STORE } from '../context.ts';
import { FlowStore } from '../store/flow-store.ts';
import type { Edge, EmberFlowOptions, Node } from '../types.ts';

export interface EmberFlowProviderSignature<NodeType extends Node = Node, EdgeType extends Edge = Edge> {
  Args: {
    /** Nodes the flow starts with (managed mode); an `<EmberFlow @nodes>` inside takes over. */
    initialNodes?: NodeType[];
    initialEdges?: EdgeType[];
    fitView?: boolean;
    initialFitViewOptions?: EmberFlowOptions<NodeType, EdgeType>['fitViewOptions'];
    initialMinZoom?: number;
    initialMaxZoom?: number;
    nodeOrigin?: EmberFlowOptions<NodeType, EdgeType>['nodeOrigin'];
    nodeExtent?: EmberFlowOptions<NodeType, EdgeType>['nodeExtent'];
    zIndexMode?: EmberFlowOptions<NodeType, EdgeType>['zIndexMode'];
  };
  Blocks: { default: [flow: FlowStore<NodeType, EdgeType>] };
}

/**
 * React Flow's `ReactFlowProvider`: owns the flow's state so components outside `<EmberFlow>` (a
 * sidebar, a toolbar) can use the hooks and the flow instance. The `<EmberFlow>` inside adopts this
 * store; its state outlives the `<EmberFlow>` being unmounted and mounted again.
 *
 * ```gjs
 * <EmberFlowProvider @initialNodes={{this.nodes}} as |flow|>
 *   <Sidebar />
 *   <EmberFlow />
 * </EmberFlowProvider>
 * ```
 *
 * The args are read once, when the provider is created.
 */
export default class EmberFlowProvider<NodeType extends Node = Node, EdgeType extends Edge = Edge> extends Component<
  EmberFlowProviderSignature<NodeType, EdgeType>
> {
  store: FlowStore<NodeType, EdgeType>;

  constructor(owner: unknown, args: EmberFlowProviderSignature<NodeType, EdgeType>['Args']) {
    super(owner as never, args);
    const options: EmberFlowOptions<NodeType, EdgeType> = {
      nodes: args.initialNodes,
      edges: args.initialEdges,
      fitView: args.fitView,
      fitViewOptions: args.initialFitViewOptions,
      minZoom: args.initialMinZoom,
      maxZoom: args.initialMaxZoom,
      nodeOrigin: args.nodeOrigin,
      nodeExtent: args.nodeExtent,
      zIndexMode: args.zIndexMode,
    };
    for (const key of Object.keys(options) as (keyof typeof options)[]) {
      if (options[key] === undefined) delete options[key];
    }
    this.store = new FlowStore<NodeType, EdgeType>(options);
    this.store.providedByProvider = true;
    associateDestroyableChild(this, this.store);
    registerDestructor(this.store, (store) => store.destroy());
  }

  @provide(STORE)
  get providedStore() {
    return this.store;
  }

  <template>{{yield this.store}}</template>
}
