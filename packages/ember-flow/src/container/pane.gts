import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { isLeftClickPan } from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';
import { classNames } from '../utils/style.ts';

interface Signature {
  Args: { store: FlowStore };
  Blocks: { default: [] };
}

/**
 * The interactive background. Pane clicks land here; the selection marquee (M4) will too.
 */
export default class Pane extends Component<Signature> {
  get panOnDrag() {
    const { store } = this.args;
    return !store.keys.selection.pressed && (store.keys.pan.pressed || store.panOnDrag);
  }

  get isSelecting() {
    const { store } = this.args;
    return store.keys.selection.pressed || (store.selectionOnDrag && !isLeftClickPan(this.panOnDrag));
  }

  get className() {
    const { store } = this.args;
    return classNames('ember-flow__pane', 'ember-flow__container', {
      draggable: this.panOnDrag === true || (Array.isArray(this.panOnDrag) && this.panOnDrag.includes(0)),
      dragging: store.paneDragging,
      selection: this.isSelecting,
      connecting: store.connection.inProgress,
    });
  }

  onClick = (event: MouseEvent) => {
    if (event.target !== event.currentTarget) return;
    this.args.store.emit('onPaneClick', event);
  };

  onContextMenu = (event: MouseEvent) => {
    if (event.target !== event.currentTarget) return;
    const { store } = this.args;
    if (Array.isArray(store.panOnDrag) && store.panOnDrag.includes(2)) {
      event.preventDefault();
      return;
    }
    store.emit('onPaneContextMenu', event);
  };

  <template>
    <div class={{this.className}} {{on "click" this.onClick}} {{on "contextmenu" this.onContextMenu}}>
      {{yield}}
    </div>
  </template>
}
