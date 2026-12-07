import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { associateDestroyableChild, registerDestructor } from '@ember/destroyable';
import { maybeConsumeStore, provide, STORE } from '../context.ts';
import ZoomPane from '../container/zoom-pane.gts';
import A11yDescriptions from './a11y-descriptions.gts';
import CaptureDom from '../modifiers/capture-dom.ts';
import SyncStore from '../modifiers/sync-store.ts';
import { FlowStore } from '../store/flow-store.ts';
import type { Edge, EmberFlowOptions, Node } from '../types.ts';

export interface EmberFlowSignature<NodeType extends Node = Node, EdgeType extends Edge = Edge> {
  Element: HTMLDivElement;
  Args: EmberFlowOptions<NodeType, EdgeType> & {
    /** Any of the other args as one object (for config-driven flows). Explicit args win. */
    options?: EmberFlowOptions<NodeType, EdgeType>;
  };
  Blocks: { default: [flow: FlowStore<NodeType, EdgeType>] };
}

/**
 * The flow. Args are React Flow's prop names; callbacks are React Flow's callback props.
 *
 * ```gjs
 * <EmberFlow @nodes={{this.nodes}} @edges={{this.edges}} @onNodesChange={{this.onNodesChange}} />
 * ```
 */
export default class EmberFlow<NodeType extends Node = Node, EdgeType extends Edge = Edge> extends Component<
  EmberFlowSignature<NodeType, EdgeType>
> {
  store: FlowStore<NodeType, EdgeType>;
  /** The options the store already holds; the first sync applies the difference. */
  syncBase: EmberFlowOptions;

  constructor(owner: unknown, args: EmberFlowSignature<NodeType, EdgeType>['Args']) {
    super(owner as never, args);
    const provided = maybeConsumeStore(this) as FlowStore<NodeType, EdgeType> | undefined;
    if (provided?.providedByProvider) {
      this.store = provided;
      this.syncBase = provided.adopt(this.resolvedOptions) as unknown as EmberFlowOptions;
      registerDestructor(this, () => provided.release());
    } else {
      this.store = new FlowStore<NodeType, EdgeType>(this.resolvedOptions);
      this.syncBase = this.optionsForSync;
      associateDestroyableChild(this, this.store);
      registerDestructor(this.store, (store) => store.destroy());
    }
  }

  @provide(STORE)
  get providedStore() {
    return this.store;
  }

  /** Internal components are not generic over the node/edge types. */
  get internalStore(): FlowStore {
    return this.store as unknown as FlowStore;
  }

  /** All args merged over `@options`; consumes every arg, so any arg change produces a new object. */
  @cached
  get resolvedOptions(): EmberFlowOptions<NodeType, EdgeType> {
    const { options, ...explicit } = this.args as EmberFlowSignature<NodeType, EdgeType>['Args'];
    const merged: Record<string, unknown> = { ...options };
    for (const [key, value] of Object.entries(explicit)) {
      if (value !== undefined) merged[key] = value;
    }
    return merged as EmberFlowOptions<NodeType, EdgeType>;
  }

  get optionsForSync(): EmberFlowOptions {
    return this.resolvedOptions as unknown as EmberFlowOptions;
  }

  <template>
    <div
      class="ember-flow {{this.store.forceColorMode}}"
      {{CaptureDom this.internalStore}}
      {{SyncStore this.internalStore this.optionsForSync this.syncBase}}
      ...attributes
    >
      <ZoomPane @store={{this.internalStore}} />
      <A11yDescriptions @store={{this.internalStore}} />
      {{yield this.store}}
    </div>
  </template>
}
