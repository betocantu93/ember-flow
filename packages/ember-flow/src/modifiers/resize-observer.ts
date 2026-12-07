import { modifier } from 'ember-modifier';
import { getDimensions } from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';

/** Port of @xyflow/vue's useResizeHandler: keeps `store.width/height` in sync with the pane. */
export default modifier<{ Element: HTMLDivElement; Args: { Positional: [store: FlowStore] } }>((element, [store]) => {
  const update = () => {
    if (!(element.checkVisibility?.() ?? true)) return;
    const size = getDimensions(element);
    if (size.width === 0 || size.height === 0) {
      store.emitError(
        'error004' as never,
        'The Ember Flow parent container needs a width and a height to render the graph.',
      );
    }
    const width = size.width || 500;
    const height = size.height || 500;
    // compare with what this modifier last wrote: reading the tracked fields here would make this
    // (autotracked) modifier consume what it writes
    if (last.width !== width) store.width = last.width = width;
    if (last.height !== height) store.height = last.height = height;
  };
  const last = { width: -1, height: -1 };

  update();
  window.addEventListener('resize', update);
  const observer = new ResizeObserver(update);
  observer.observe(element);

  return () => {
    window.removeEventListener('resize', update);
    observer.disconnect();
  };
});
