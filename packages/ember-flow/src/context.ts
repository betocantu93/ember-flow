/**
 * The only module that touches the context library (see DESIGN.md 2.4). Swap the implementation here
 * when Ember ships a native context API; nothing else imports `ember-provide-consume-context`.
 */
import { provide, getContext, hasContext } from 'ember-provide-consume-context';
import { initialize } from 'ember-provide-consume-context/initializers/glimmer-overrides';
import { getOwner } from '@ember/owner';
import type { FlowStore } from './store/flow-store.ts';

export const STORE = 'ember-flow:store';
export const NODE_ID = 'ember-flow:node-id';
export const EDGE_ID = 'ember-flow:edge-id';

const INSTALLED = Symbol.for('ember-flow.context-installed');

/**
 * Installs the context runtime once. It patches Glimmer's render environment, so it must run before
 * the first render that provides context: importing `ember-xyflow` does it (this module calls it on
 * load). It is exported for apps that load Ember Flow lazily and want to install it up front.
 */
export function setupEmberFlow(): void {
  const g = globalThis as Record<symbol, unknown>;
  if (g[INSTALLED]) return;
  g[INSTALLED] = true;
  initialize();
}

export { provide };

/**
 * `hasContext`, safe in a `renderComponent` root. Such a root's owner defaults to a plain `{}`, and
 * when no provider is found the library falls back to `owner.lookup('renderer:-dom')`, which throws.
 * A provider inside the root is found before that fallback, so a missing `lookup` means none.
 */
function has(context: object, key: string): boolean {
  const owner = getOwner(context) as { lookup?: unknown } | undefined;
  if (owner && typeof owner.lookup !== 'function') {
    try {
      return hasContext(context, key as never);
    } catch {
      return false;
    }
  }
  return hasContext(context, key as never);
}

export function consumeStore(context: object): FlowStore {
  const store = has(context, STORE) ? (getContext(context, STORE) as FlowStore) : undefined;
  if (!store) {
    throw new Error(
      '[Ember Flow]: no flow found. Ember Flow components and hooks must be rendered inside <EmberFlow> or <EmberFlowProvider>.',
    );
  }
  return store;
}

export function maybeConsumeStore(context: object): FlowStore | undefined {
  return has(context, STORE) ? (getContext(context, STORE) as FlowStore) : undefined;
}

export function consumeNodeId(context: object): string | undefined {
  return has(context, NODE_ID) ? (getContext(context, NODE_ID) as string) : undefined;
}

export function consumeEdgeId(context: object): string | undefined {
  return has(context, EDGE_ID) ? (getContext(context, EDGE_ID) as string) : undefined;
}

// Must run before the first render that provides context (see above).
setupEmberFlow();
