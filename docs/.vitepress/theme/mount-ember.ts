/**
 * The bridge between VitePress (Vue) and Ember: everything that touches Ember at runtime lives here
 * and in `docs/demos/`, and is only ever loaded in the browser (see EmberDemo.vue).
 *
 * `renderComponent` (RFC 1099, public since ember-source 6.x) renders a component into an element
 * with no Application, router or resolver. Its signature in ember-source 7.4.2 is
 * `renderComponent(component, { into, owner?, env?, args? }): { destroy(): void }`.
 *
 * `owner` is optional (it defaults to a fresh `{}`), but ember-source caches one renderer per owner
 * and warns that several renderers on a page can conflict over tracking frames. So all demos share
 * one plain-object owner: Ember Flow looks up no services, so nothing more is needed. A demo that
 * injects services would need a real owner (an `ApplicationInstance`) passed here instead.
 */
import { renderComponent } from '@ember/renderer';
import { setupEmberFlow } from 'ember-xyflow';
import 'ember-xyflow/style.css';

// Importing 'ember-xyflow' already installs the context runtime; calling it is explicit and idempotent.
setupEmberFlow();

const owner = {};

export function mount(component: object, into: Element): { destroy(): void } {
  return renderComponent(component, { into, owner });
}
