import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import type { Transform } from '@xyflow/system';
import Drag, { type DragEventArgs } from '../modifiers/drag.ts';
import liveTransform from '../modifiers/live-transform.ts';
import type { FlowStore } from '../store/flow-store.ts';
import { arrowKeyDiffs } from '../utils/a11y.ts';
import { classNames, styleString } from '../utils/style.ts';

interface Signature {
  Args: { store: FlowStore };
}

const outerTransform = ([x, y, zoom]: Transform) => `translate(${x}px,${y}px) scale(${zoom})`;
const applyTransform = (element: Element, transform: Transform) => {
  (element as HTMLElement).style.transform = outerTransform(transform);
};

const focusOnInsert = modifier((element: HTMLElement, [enabled]: [boolean]) => {
  if (enabled) element.focus({ preventScroll: true });
});

/** Port of @xyflow/vue's NodesSelection: the draggable box around a multi-node selection. */
export default class NodesSelection extends Component<Signature> {
  @tracked dragging = false;

  setDragging = (dragging: boolean) => {
    this.dragging = dragging;
  };

  get bounds() {
    const { store } = this.args;
    // read the tracked lookup so the box follows the nodes while they move
    const selected = store.nodes.filter((node) => node.selected).map((node) => store.nodeLookup.get(node.id) ?? node);
    return store.getNodesBounds(selected);
  }

  get visible() {
    const { width, height } = this.bounds;
    return !this.args.store.userSelectionActive && width > 0 && height > 0;
  }

  get outerStyle() {
    return styleString({ transform: outerTransform(this.args.store.transform) });
  }

  get innerStyle() {
    const { x, y, width, height } = this.bounds;
    return styleString({ width: `${width}px`, height: `${height}px`, top: `${y}px`, left: `${x}px` });
  }

  get outerClass() {
    return classNames('ember-flow__nodesselection', 'ember-flow__container', this.args.store.noPanClassName);
  }

  onDragStart = (args: DragEventArgs) => {
    this.args.store.emit('onSelectionDragStart', args);
    this.args.store.emit('onNodeDragStart', args);
  };

  onDrag = (args: DragEventArgs) => {
    this.args.store.emit('onSelectionDrag', args);
    this.args.store.emit('onNodeDrag', args);
  };

  onDragStop = (args: DragEventArgs) => {
    this.args.store.emit('onSelectionDragStop', args);
    this.args.store.emit('onNodeDragStop', args);
  };

  onContextMenu = (event: MouseEvent) => {
    this.args.store.emit('onSelectionContextMenu', { event, nodes: this.args.store.getSelectedNodes() });
  };

  onKeyDown = (event: KeyboardEvent) => {
    const { store } = this.args;
    if (store.disableKeyboardA11y) return;
    const diff = arrowKeyDiffs[event.key];
    if (diff) {
      event.preventDefault();
      store.moveSelectedNodes(diff, event.shiftKey);
    }
  };

  <template>
    {{#if this.visible}}
      <div class={{this.outerClass}} style={{this.outerStyle}} {{liveTransform @store applyTransform}}>
        <div
          class="ember-flow__nodesselection-rect {{if this.dragging 'dragging'}}"
          style={{this.innerStyle}}
          tabindex={{if @store.disableKeyboardA11y undefined "-1"}}
          {{on "contextmenu" this.onContextMenu}}
          {{on "keydown" this.onKeyDown}}
          {{focusOnInsert (if @store.disableKeyboardA11y false true)}}
          {{Drag
            @store
            onDragStart=this.onDragStart
            onDrag=this.onDrag
            onDragStop=this.onDragStop
            onDraggingChange=this.setDragging
          }}
        ></div>
      </div>
    {{/if}}
  </template>
}
