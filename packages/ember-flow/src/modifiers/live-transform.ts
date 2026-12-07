import { modifier } from 'ember-modifier';
import type { Transform } from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';

/**
 * The pan / zoom fast path for one element: while a gesture runs, the store does not write its
 * tracked `transform` (that would revalidate every rendered node and edge each frame); instead
 * `apply` is called with each new transform to update the element directly. When the gesture ends
 * the tracked transform is committed and the template renders the same values.
 *
 * `apply` must compute exactly what the template binds, from the transform it is given, and should
 * be a stable function (a class field), so the modifier is not reinstalled.
 */
const liveTransform = modifier<{
  Element: Element;
  Args: { Positional: [store: FlowStore, apply: (element: Element, transform: Transform) => void] };
}>((element, [store, apply]) => store.onLiveTransform((transform) => apply(element, transform)));

export default liveTransform;
