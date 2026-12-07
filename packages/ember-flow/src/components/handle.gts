import Component from '@glimmer/component';
import { Position, type HandleType } from '@xyflow/system';
import { consumeNodeId, consumeStore } from '../context.ts';
import { classNames } from '../utils/style.ts';

export interface HandleSignature {
  Element: HTMLDivElement;
  Args: {
    type?: HandleType;
    position?: Position;
    id?: string | null;
    isConnectable?: boolean;
    isConnectableStart?: boolean;
    isConnectableEnd?: boolean;
  };
  Blocks: { default: [] };
}

/**
 * A connection point on a node. Rendered inside a node component; reads the node id from context.
 * (Connecting by drag and click lands in M4; this renders the handle and its measurable bounds.)
 */
export default class Handle extends Component<HandleSignature> {
  store = consumeStore(this);
  nodeId = consumeNodeId(this) ?? '';

  get type(): HandleType {
    return this.args.type ?? 'source';
  }

  get position(): Position {
    return this.args.position ?? Position.Top;
  }

  get handleId(): string | null {
    return this.args.id ?? null;
  }

  get isConnectable(): boolean {
    return this.args.isConnectable ?? this.store.nodesConnectable;
  }

  get ariaLabel() {
    return this.store.ariaLabelConfig['handle.ariaLabel'];
  }

  get className() {
    const { store } = this;
    const connectableStart = this.args.isConnectableStart ?? true;
    const connectableEnd = this.args.isConnectableEnd ?? true;
    return classNames(
      'ember-flow__handle',
      `ember-flow__handle-${this.position}`,
      this.handleId && `ember-flow__handle-${this.handleId}`,
      store.noDragClassName,
      store.noPanClassName,
      this.type,
      {
        connectable: this.isConnectable,
        connectablestart: connectableStart,
        connectableend: connectableEnd,
        connectionindicator: this.isConnectable && connectableStart,
      },
    );
  }

  <template>
    <div
      data-id="{{this.store.id}}-{{this.nodeId}}-{{this.handleId}}-{{this.type}}"
      data-handleid={{this.handleId}}
      data-nodeid={{this.nodeId}}
      data-handlepos={{this.position}}
      aria-label={{this.ariaLabel}}
      class={{this.className}}
      ...attributes
    >
      {{yield}}
    </div>
  </template>
}
