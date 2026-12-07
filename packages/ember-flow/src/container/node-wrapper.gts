import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { getNodeDimensions, nodeHasDimensions } from '@xyflow/system';
import { NODE_ID, provide } from '../context.ts';
import ObserveNode from '../modifiers/observe-node.ts';
import { builtinNodeTypes } from '../nodes/index.ts';
import type { FlowStore } from '../store/flow-store.ts';
import type { InternalNode, NodeComponent } from '../types.ts';
import { classNames, styleString } from '../utils/style.ts';

interface Signature {
  Args: { id: string; store: FlowStore; resizeObserver: ResizeObserver | null };
}

/** Port of @xyflow/vue's NodeWrapper: positions, sizes and measures one node; renders its type component. */
export default class NodeWrapper extends Component<Signature> {
  @provide(NODE_ID)
  get nodeId() {
    return this.args.id;
  }

  /** Per-key tag: a change to another node does not re-render this one. */
  get node(): InternalNode | undefined {
    return this.args.store.nodeLookup.get(this.args.id);
  }

  get isDraggable() {
    return this.node?.draggable ?? this.args.store.nodesDraggable;
  }

  get isSelectable() {
    return this.node?.selectable ?? this.args.store.elementsSelectable;
  }

  get isConnectable() {
    return this.node?.connectable ?? this.args.store.nodesConnectable;
  }

  get isFocusable() {
    return this.node?.focusable ?? this.args.store.nodesFocusable;
  }

  @cached
  get typeInfo(): { name: string; component: NodeComponent } {
    const name = this.node?.type || 'default';
    const registered = this.args.store.nodeTypes[name] ?? builtinNodeTypes[name];
    if (registered) return { name, component: registered };
    return { name: 'default', component: builtinNodeTypes['default']! };
  }

  get className() {
    const node = this.node!;
    const { store } = this.args;
    return classNames(
      'ember-flow__node',
      `ember-flow__node-${this.typeInfo.name}`,
      this.isDraggable && store.noPanClassName,
      {
        draggable: this.isDraggable,
        selected: node.selected,
        selectable: this.isSelectable,
        parent: node.internals.isParent,
      },
      node.class ?? undefined,
    );
  }

  get style() {
    const node = this.node!;
    const userStyle = { ...node.style };
    const isMeasured = !!node.internals.handleBounds;
    const width = node.width ?? (isMeasured ? undefined : node.initialWidth);
    const height = node.height ?? (isMeasured ? undefined : node.initialHeight);
    if (userStyle.width == null && width != null) userStyle.width = width;
    if (userStyle.height == null && height != null) userStyle.height = height;
    const zIndex = node.internals.z ?? Number(userStyle.zIndex ?? 0);
    const { x, y } = node.internals.positionAbsolute;
    const hasPointerEvents = this.isSelectable || this.isDraggable;
    return styleString(
      {
        visibility: nodeHasDimensions(node) ? 'visible' : 'hidden',
        zIndex,
        transform: `translate(${x}px,${y}px)`,
        pointerEvents: hasPointerEvents ? 'all' : 'none',
      },
      userStyle,
    );
  }

  get dimensions() {
    return getNodeDimensions(this.node!);
  }

  get ariaDescribedBy() {
    return this.args.store.disableKeyboardA11y ? undefined : `ember-flow__node-desc-${this.args.store.id}`;
  }

  <template>
    {{#let this.node as |node|}}
      {{#if node}}
        {{#unless node.hidden}}
          <div
            data-id={{node.id}}
            class={{this.className}}
            style={{this.style}}
            tabindex={{if this.isFocusable "0"}}
            role={{if this.isFocusable (if node.ariaRole node.ariaRole "group")}}
            aria-describedby={{this.ariaDescribedBy}}
            aria-label={{node.ariaLabel}}
            aria-roledescription="node"
            {{ObserveNode
              @store
              @resizeObserver
              node.id
              type=node.type
              sourcePosition=node.sourcePosition
              targetPosition=node.targetPosition
            }}
          >
            <this.typeInfo.component
              @id={{node.id}}
              @type={{node.type}}
              @data={{node.data}}
              @selected={{if node.selected true false}}
              @dragging={{if node.dragging true false}}
              @draggable={{this.isDraggable}}
              @selectable={{this.isSelectable}}
              @deletable={{if node.deletable node.deletable true}}
              @isConnectable={{this.isConnectable}}
              @zIndex={{node.internals.z}}
              @positionAbsoluteX={{node.internals.positionAbsolute.x}}
              @positionAbsoluteY={{node.internals.positionAbsolute.y}}
              @width={{this.dimensions.width}}
              @height={{this.dimensions.height}}
              @parentId={{node.parentId}}
              @sourcePosition={{node.sourcePosition}}
              @targetPosition={{node.targetPosition}}
              @dragHandle={{node.dragHandle}}
            />
          </div>
        {{/unless}}
      {{/if}}
    {{/let}}
  </template>
}
