# Ember Flow: design

Ember port of xyflow (React Flow / Svelte Flow / Vue Flow) on top of `@xyflow/system`.
Status: M0-M5 implemented (the vendored Playwright suite passes on Chromium: 85 passed, 0 failed); M6-M8 open. Design date: 2026-12-07.

Reference checkout: `/home/user/xyflow` at `be5dc66a0918e1b8c0ab42cdf5b723eed4241036`.
Primary model: `packages/vue` (`@xyflow/vue` 2.0.3). Where Vue and React disagree, this document says which one Ember follows.

## 0. Verified facts this design rests on

| Fact | Source |
|---|---|
| Installed `ember-source` is 7.4.2 (npm `latest`); it ships `@ember/reactive/collections` (`trackedMap`, `trackedSet`, `trackedArray`, `trackedObject`) and `renderComponent` in `@ember/renderer` | `node_modules/ember-source/types/stable` |
| `ember-source` 7.4.2 has **no** provide/consume context API and no signals/cell API | grep of `dist/` and `types/` |
| `ember-provide-consume-context` 0.10.0 (2026-06-04, peer `ember-source >= 6.0.0`) works by patching `LowLevelVM.prototype.evaluateOuter` from an app initializer (`initializers/glimmer-overrides`); 7.4.2 still has `evaluateOuter` | tarball + `dist/dev/packages/shared-chunks/render-*.js` |
| `ember-strict-application-resolver` (used by the blueprint's demo app and test app) does not run addon initializers | grep of its `dist/` |
| `@xyflow/system` 1.0.1 is ESM-only, exports only `.`, but its tarball contains `src/styles/{init,base,style,node-resizer,xy-theme}.css` | `npm pack` listing |
| Upstream CSS uses `xy-flow__*` class names renamed per framework by `postcss-rename` (`className.replace('xy', LIB)`); CSS variables stay `--xy-*` | `tooling/postcss-config` |
| `onNodesChange` receives a `NodeChangeset` (`changes.applyTo(nodes)`), `applyNodeChanges` still exists | `packages/system/src/changes` |
| `reconnect-edge.spec.ts` imports `../../../packages/system/src/utils/edges/general` (a path relative to the xyflow repo) | spec line 2 |
| `playwright.shared.config.ts` starts the server with `pnpm --filter=${framework}-examples run dev --port ${port}` | file |
| VitePress stable is 1.6.4, 2.0 still alpha (alpha.21, 2026-10-25). `renderComponent` is public in `@ember/renderer` | `npm view`, ember-source types |
| `ember-flow` is unclaimed on npm | `npm view` 404, but npm refused it at publish as too similar to `emberflow`; published as `ember-xyflow` |

## 1. Repo layout

**Decision: convert to a pnpm monorepo that mirrors xyflow's paths.** The vendored spec and shared Playwright config contain repo-relative assumptions (`packages/system/...`, `--filter=ember-examples`); mirroring the paths is the only way to run them byte-identical.

```
ember-flow/
├── package.json                  # private root; scripts: build, lint, test, test:e2e, sync:e2e
├── pnpm-workspace.yaml           # packages/ember-flow, examples/*, docs, tests/playwright
├── DESIGN.md
├── scripts/
│   └── sync-xyflow-tests.mjs     # vendors specs at a pinned commit (see 1.2)
├── packages/
│   ├── ember-flow/               # the blueprint addon, moved as-is (src/, tests/, rollup, vite, glint)
│   │   ├── src/
│   │   │   ├── index.ts          # public entry point (only public import path besides css)
│   │   │   ├── components/       # EmberFlow, Handle, Background, Controls, MiniMap, Panel, ...
│   │   │   ├── container/        # ZoomPane, Pane, Viewport, NodeRenderer, EdgeRenderer (private)
│   │   │   ├── modifiers/        # pan-zoom, drag, observe-node, resizer, minimap, sync-store (private)
│   │   │   ├── store/            # FlowStore, actions, commit, fit-view, key-press
│   │   │   ├── hooks/            # useEmberFlow, useNodesData, ...
│   │   │   ├── context.ts        # the only file that touches the context library
│   │   │   ├── styles/           # base.css, style.css (postcss sources)
│   │   │   └── types/
│   │   └── tests/                # QUnit rendering tests (testem, as scaffolded)
│   └── system/src/utils/edges/general.ts   # 1-line shim, NOT a workspace package (see 1.2)
├── examples/
│   └── ember/                    # package name "ember-examples"; Vite + Embroider app
│       ├── app/router.ts         # /examples/* and /tests/generic/*path
│       ├── app/examples/         # backgrounds, color-mode, shadow-dom, overview, ...
│       └── app/generic-tests/    # <dir>/<name>.ts configs + components/, harness Flow.gts
├── docs/                         # VitePress site, live Ember demos via renderComponent (section 7)
└── tests/
    └── playwright/
        ├── e2e/                  # vendored verbatim, never edited
        ├── playwright.shared.config.ts   # vendored verbatim
        ├── playwright.ember.config.ts    # ours
        ├── UPSTREAM.json         # pinned commit + sha256 per vendored file
        └── package.json
```

The blueprint's `demo-app/` and root `index.html` are deleted; `examples/ember` replaces them. The addon keeps `tests/index.html` + testem for QUnit.

### 1.1 Playwright wiring

```ts
// tests/playwright/playwright.ember.config.ts
import { defineConfig } from '@playwright/test';
import { sharedConfigWithPort } from './playwright.shared.config';
export default defineConfig(sharedConfigWithPort({ port: 4200, framework: 'ember' }));
```

- Port **4200** (react 3000, vue 3001, svelte 5173 are taken upstream).
- webServer comes from the shared config unchanged: `pnpm --filter=ember-examples run dev --port 4200`. Therefore `examples/ember/package.json` has `"name": "ember-examples"` and `"dev": "vite"`.
- `examples/ember` depends on `ember-flow: workspace:*` and consumes its `dist/`; root `dev` script runs the addon's `rollup --watch` + css watch alongside.
- `tests/playwright/package.json`: `"test:ember": "FRAMEWORK=ember playwright test -c playwright.ember.config.ts"`, `"test:ember:ui"`, devDep `@playwright/test ^1.65.1` (same as upstream).
- Browsers: chromium, firefox, webkit as in the shared config. CI job `e2e` runs all three; local default is `--project=chromium`.
- Router: `location = 'history'`; Vite dev server SPA fallback serves deep links.

### 1.2 Vendoring the specs

`node scripts/sync-xyflow-tests.mjs [--ref <sha>] [--check]`

1. Shallow-fetches `xyflow/xyflow` at the ref (default: the commit in `UPSTREAM.json`, initially `be5dc66a0918e1b8c0ab42cdf5b723eed4241036`).
2. Copies `tests/playwright/e2e/**` and `tests/playwright/playwright.shared.config.ts` byte-for-byte.
3. Writes `UPSTREAM.json` (`repo`, `commit`, `date`, `files: {path: sha256}`).
4. Prints the diff of `examples/vue/src/generic-tests/**`, `examples/vue/router.ts` test routes and `examples/vue/src/{Backgrounds,ColorMode,ShadowDom}` between the old and new pin, as the porting to-do list.
5. `--check` (run in CI lint job) recomputes hashes and fails if any vendored file was edited.

`packages/system/src/utils/edges/general.ts` is our own file: `export { reconnectEdge, addEdge } from '@xyflow/system';`. It makes the relative import in `reconnect-edge.spec.ts` resolve without touching the spec, and it tests the exact system version we ship. `@xyflow/system` is a root devDependency so the shim resolves it.

## 2. Public API

Package: `ember-xyflow`, v2 addon, strict-mode gjs/gts only. Peers: `ember-source >= 6.8` (first line with `@ember/reactive/collections`; confirm in M0, see R4), `@glimmer/component >= 2`. Dependencies: `@xyflow/system ^1.0.1`, `ember-modifier ^4.3`, `ember-provide-consume-context ^0.10`, `@embroider/addon-shim`, `decorator-transforms`. The `.try.mjs` scenarios below 6.8 are removed.

Everything is imported from `ember-xyflow` (components, hooks, utils, types) plus `ember-xyflow/style.css` and `ember-xyflow/base.css`. No app-tree re-exports (`addon.appReexports` is emptied): there is nothing resolvable by string.

### 2.1 `<EmberFlow>`

```gts
import { EmberFlow, Background, Controls, MiniMap, addEdge } from 'ember-xyflow';
import 'ember-xyflow/style.css';

<template>
  <EmberFlow
    @nodes={{this.nodes}} @edges={{this.edges}}
    @onNodesChange={{this.onNodesChange}} @onEdgesChange={{this.onEdgesChange}}
    @onConnect={{this.onConnect}} @nodeTypes={{this.nodeTypes}} @fitView={{true}}
    as |flow|
  >
    <Background /> <Controls /> <MiniMap />
  </EmberFlow>
</template>
```

- **Args** are the React Flow prop names, verbatim and camelCase (`@minZoom`, `@panOnScroll`, `@deleteKeyCode`, `@isValidConnection`, `@colorMode`, `@forceColorMode`, ...). The list is `VueFlowProps` from `packages/vue/src/types/flow.ts`, which is the freshest superset.
- **Events** are React-style callback args (`@onNodeClick`, `@onPaneClick`, `@onConnect`, `@onMoveEnd`, `@onClickConnectStart`, ...). Not DOM events, not `{{on}}`. The upstream generic-test configs already use these names, so they port unchanged.
- **`@options`**: an object with any of the args above; explicit args win. Glimmer has no arg splat, and config-driven flows (and the generic-tests harness, which gets a `flowProps` object) need one. Resolution is one util: `arg(name) = args[name] ?? args.options?.[name] ?? default`.
- **`@id`**: flow id used in marker ids, pattern ids and aria ids. Defaults to a per-instance counter (`"1"`, `"2"`, ...), deterministic, matching what the edge spec expects (`url('#1__type=arrow')`).
- **Block**: default block renders inside `.ember-flow`, outside the viewport (not panned), and yields the `EmberFlowInstance`. `...attributes` goes on the root `.ember-flow` div.
- **Root DOM**: `<div class="ember-flow {{forceColorMode}}">`. Like Vue, no `data-theme` on the wrapper (the props spec asserts its absence); theming rides on `color-scheme`.

**Controlled vs managed nodes/edges** (one rule, decided per collection at construction, a dev-mode warning if it flips):

| Passed | Mode | Behaviour |
|---|---|---|
| `@nodes` + `@onNodesChange` | controlled (React semantics) | Store emits a `NodeChangeset`; the user does `this.nodes = changes.applyTo(this.nodes)`. `applyNodeChanges(nodes, changes)` is also exported (nodes first, as in `@xyflow/system`'s `changes/apply.ts`). |
| `@nodes` without `@onNodesChange` | managed (Vue `v-model` / React `defaultNodes` semantics) | `@nodes` seeds the store and re-seeds whenever the arg identity changes; the store auto-applies its own changes. Read back with `flow.getNodes()`, `useNodes(this)`, or `@onNodesUpdate`(next array). |
| neither | managed, empty | driven through the instance (`flow.addNodes`, `setNodes`). |

Same for `@edges` / `@onEdgesChange`. `@viewport` + `@onViewportChange` is controlled; `@defaultViewport` otherwise. Node and edge objects are treated as immutable: a change means a new object (system's adoption reuses `InternalNode`s by reference equality).

### 2.2 Component map

| xyflow | Ember Flow | Notes |
|---|---|---|
| `ReactFlow` / `VueFlow` | `<EmberFlow>` | above |
| `ReactFlowProvider` | `<EmberFlowProvider>` | creates and provides a store so siblings of `<EmberFlow>` can use hooks; `<EmberFlow>` reuses an ancestor store if present, else creates its own |
| `nodeTypes` | `@nodeTypes={{hash-like object}}` | plain object `Record<string, NodeComponent>`; values are component classes or template-only components. Built-ins `input`, `default`, `output`, `group` merged underneath. Unknown type falls back to `default` and reports through `@onError` (reuse system's error codes) |
| node component props | args `@id @data @type @selected @dragging @draggable @selectable @deletable @isConnectable @zIndex @width @height @positionAbsoluteX @positionAbsoluteY @sourcePosition @targetPosition @dragHandle @parentId` | `NodeProps<NodeType>`; exported signature type `NodeComponent<N>` |
| `edgeTypes` | `@edgeTypes` | same shape; built-ins `default` (bezier), `straight`, `step`, `smoothstep`, `simplebezier` |
| edge component props | `EdgeProps` as args (`@id @source @target @sourceX ... @markerStart @markerEnd @data @selected @label ...`) | rendered inside the edge `<svg><g>` |
| `Handle` | `<Handle @type="source" @position={{Position.Right}} @id=.. @isConnectable=.. @isValidConnection=.. @onConnect=.. />` | reads node id from context; block content allowed; `...attributes` |
| `BaseEdge`, `BezierEdge`, `StraightEdge`, `StepEdge`, `SmoothStepEdge`, `SimpleBezierEdge`, `EdgeText` | same names | |
| `EdgeLabelRenderer` | `<EdgeLabelRenderer>` | `{{#in-element store.edgeLabelEl insertBefore=null}}` into `.ember-flow__edgelabel-renderer` |
| `ViewportPortal` | `<ViewportPortal>` | `in-element` into `.ember-flow__viewport-portal` |
| `Background` | `<Background @variant @gap @size @offset @color @bgColor @lineWidth @id @patternClassName />` | implements `offset`; pattern id is `pattern-${flowId}${id ?? ''}` (React/Vue formula) |
| `Controls`, `ControlButton` | same | block yields extra buttons |
| `MiniMap` | `<MiniMap>` | `@nodeComponent` for custom minimap nodes; XYMinimap modifier |
| `Panel` | `<Panel @position="top-right">` | |
| `NodeToolbar` | `<NodeToolbar @isVisible @position @align @offset @nodeId>` | portals into `.ember-flow__viewport-portal` sibling layer like React; carries `data-id={{nodeId}}` and class `ember-flow__node-toolbar` |
| `EdgeToolbar` | `<EdgeToolbar>` | |
| `NodeResizer`, `NodeResizeControl` | same | XYResizer modifier |
| `ConnectionLine` custom | `@connectionLineComponent` | args = `ConnectionLineComponentProps` |
| Vue slots (`node-<type>`, `zoom-pane`) | not ported | components-as-args only |
| `useNodesState` / `useEdgesState` | not ported | `@tracked nodes` + `changes.applyTo` is already that |

### 2.3 Hooks

**Decision: plain functions that take the calling component as first argument**, built on `getContext(this, key)`. No resources library, no services (a service cannot be per-instance). They work in field initializers and getters.

```ts
class MyNode extends Component<NodeSignature> {
  flow = useEmberFlow(this);                       // stable instance, safe to capture
  connections = useNodeConnections(this, { handleType: 'target' });   // { current } reactive box
  get sources() { return useNodesData(this, this.connections.current.map(c => c.source)).current; }
}
```

| React / Vue | Ember Flow | Returns |
|---|---|---|
| `useReactFlow` / `useVueFlow` | `useEmberFlow(ctx)` | `EmberFlowInstance`: `getNodes/setNodes/addNodes/getNode/getInternalNode/updateNode/updateNodeData/getEdges/setEdges/addEdges/updateEdge/updateEdgeData/deleteElements/getIntersectingNodes/isNodeIntersecting/getNodesBounds/getHandleConnections/toObject`, viewport helpers `zoomIn/zoomOut/zoomTo/getZoom/setViewport/getViewport/setCenter/fitView/fitBounds/screenToFlowPosition/flowToScreenPosition` (all return `Promise<boolean>` where upstream does), `viewportInitialized` |
| `useStore` / `useStoreApi` / `useVueFlowStore` | `useStore(ctx)` | the `FlowStore` itself; reading a field in a getter/template is the "selector". No selector function, no equality fn: autotracking does it |
| `useNodes`, `useEdges`, `useViewport` | same names | `{ current }`; `current` reads `store.nodes` / `store.edges` / `store.viewport` |
| `useNode(id?)`, `useInternalNode(id?)`, `useEdge(id?)` | same | `{ current }`, per-id granular through the tracked lookups; id defaults to the context node/edge |
| `useNodeId` | `useNodeId(ctx)` | `string \| undefined` |
| `useNodesData(ids)` | `useNodesData(ctx, ids)` | `{ current }`: `{id, type, data}` (array for array input), memoized with `shallowNodeData` from system so identity is stable when unrelated nodes change |
| `useNodeConnections` (`useHandleConnections` is its deprecated alias upstream: export the alias too) | `useNodeConnections(ctx, { id?, handleType?, handleId?, onConnect?, onDisconnect? })` | `{ current }`; callbacks fired from the store's connection-lookup diff |
| `useConnection` | `useConnection(ctx)` | `{ current: ConnectionState }` |
| `useNodesInitialized` | same | `{ current: boolean }` |
| `useUpdateNodeInternals` | same | `(id \| id[]) => void` |
| `useKeyPress(code)` | `useKeyPress(ctx, code)` | `{ current: boolean }`, listeners torn down with `ctx` (`registerDestructor`) |
| `useOnSelectionChange`, `useOnViewportChange` | same, `(ctx, {onChange...})` | unsubscribes on `ctx` destruction |

`{ current }` boxes are tiny classes with a `@cached get current()`; they exist so a hook can be stored in a field once and stay reactive. For template-only components there is `<FlowContext as |ctx|>` yielding `{ flow, store, nodeId, edgeId }`.

### 2.4 Context mechanism

**Decision: `ember-provide-consume-context` 0.10, wrapped by `src/context.ts`.** Ember 7.4 has no native context, and real component-tree context (not DOM-ancestry lookup) is required because toolbars and edge labels render through `in-element` portals and hooks run in class bodies with no element.

- Keys: `ember-flow:store` (FlowStore), `ember-flow:node-id`, `ember-flow:edge-id`, `ember-flow:node-connectable`. Provided with `@provide` getters on `EmberFlow`/`EmberFlowProvider`, `NodeWrapper`, `EdgeWrapper`.
- Only `context.ts` imports the library (`provide`, `getContext`). First-party private components (`ZoomPane`, `Pane`, `NodeRenderer`, `NodeWrapper`, ...) do **not** use context: they receive `@store` as an arg. Context is only for the user-facing boundary (`Handle`, plugins, hooks). This keeps the blast radius of the library to one file and lets us swap in a native Ember context API when one ships.
- Initialization: the library needs its Glimmer patch applied once. Classic/compat apps get it through the library's own app re-exported initializer. Strict-resolver apps (the blueprint default) do not, so `ember-xyflow` exports `setupEmberFlow()` which calls the library's `initialize()` behind a `globalThis[Symbol.for('ember-flow.context-installed')]` guard; `context.ts` asserts in dev with a one-line fix-it message if a `getContext` call finds the patch missing. Docs "Getting started" step 2 is that call in `app.ts`. See R1 for the spike and the fallback.

## 3. Reactivity and store

### 3.1 FlowStore

One plain class per flow (`store/flow-store.ts`), no Ember base class, destroyed via `associateDestroyableChild(owner component, store)`.

| State | Representation | Why |
|---|---|---|
| `nodes`, `edges` | `@tracked` array references, replaced wholesale, never mutated | same as Vue `shallowRef` / Svelte `$state.raw`; node `data` can be huge |
| `nodeLookup`, `parentLookup`, `edgeLookup` | `trackedMap` from `@ember/reactive/collections` | per-key tags give per-node re-render granularity |
| `systemNodeLookup`, `systemParentLookup`, `systemEdgeLookup`, `connectionLookup` | plain `Map`s handed to `@xyflow/system` | system mutates these freely in hot paths (`adoptUserNodes`, `updateNodeInternals`, `updateAbsolutePositions`, XYDrag); no tracking overhead, no backtracking hazards |
| `connectionLookup` readers | plain Map + `@tracked connectionRev` bumped in `commitEdges` | system owns the nested map shape |
| `viewport` (`{x,y,zoom}`), `width`, `height`, `connection`, `userSelectionRect`, `nodesSelectionActive`, `userSelectionActive`, `paneDragging`, `multiSelectionActive`, `ariaLiveMessage`, `fitViewQueued`, `viewportInitialized` | individual `@tracked` fields | scalars; `viewport` replaced as a new object per pan frame |
| config (`minZoom`, `nodesDraggable`, `snapGrid`, key codes, callbacks, ...) | `@tracked` fields with upstream defaults (copy `packages/vue/src/store/state.ts`) | written only by the sync modifier (3.2) |
| `panZoom`, `domNode`, `viewportEl`, `edgeLabelEl`, `portalEl` | `@tracked`, set by modifiers | consumers (`in-element` targets) must re-render when they appear |
| derived: `nodeIds`, `visibleNodeIds`, `visibleEdges` (layouted + z-indexed), `selectedNodes`, `nodesInitialized`, `markers` | `@cached` getters | `nodeIds` returns the previous array when membership is unchanged (Vue's trick) so `{{#each}}` does not re-diff on every drag frame |

**Commit layer** (port of `packages/vue/src/store/commit.ts`, the single write path):

- `commitNodes(nodes, checkEquality = true)`: `adoptUserNodes(nodes, systemNodeLookup, systemParentLookup, opts)` -> set `this.nodes` -> `syncLookups(updatedNodes)` which writes into the `trackedMap` **only the ids system reports as changed** (set/delete), then resolves a queued `fitView` if `nodesInitialized`.
- `commitEdges(edges)`: `updateConnectionLookup(connectionLookup, systemEdgeLookup, edges)` -> mirror `updatedEdges` into `edgeLookup`, bump `connectionRev`, fire `useNodeConnections` callbacks.
- `syncLookups` is also called after `updateNodeInternals` and after XYDrag position updates.

**Glimmer rule the whole design obeys:** tracked state is never written while rendering. All writes originate from (a) DOM/system event callbacks, (b) ResizeObserver callbacks, (c) modifier install/update (post-render), (d) user calls on the instance. No store writes in constructors of child components, getters or helpers. The store constructor itself applies the initial args synchronously (nothing has been read yet), so the first paint is correct with no extra pass.

### 3.2 Args -> store

**Decision: a `syncStore` modifier on the root element, the equivalent of React's `StoreUpdater` / Vue's `useWatchProps`.** It consumes every arg (through the `arg()` resolver), keeps the previous values, and on update writes only fields whose value changed; `nodes`/`edges` go through `commitNodes`/`commitEdges`; `minZoom`/`maxZoom`/`translateExtent` also call `panZoom.setScaleExtent/setTranslateExtent`; `nodeExtent`/`nodeOrigin` trigger `commitNodes(nodes, false)`. Args changing costs one extra render in the same run loop, before paint, which is what every upstream port does (post-render effect). Deriving config lazily from args was rejected: nodes/edges need an imperative adoption step anyway, and two mechanisms are worse than one.

### 3.3 `@xyflow/system` instances

| System API | Lives in | Wiring |
|---|---|---|
| `XYPanZoom` | `panZoom` modifier on `.ember-flow__renderer` (ZoomPane) | install: create with `domNode`, extents, initial viewport; `onPanZoom` -> `store.viewport = ...` + `@onMove`; `onDraggingChange` -> `store.paneDragging`; `onPanZoomStart/End` -> callbacks. `store.panZoom = instance`. Modifier update: `instance.update({ panOnDrag, panOnScroll, zoomOnScroll, zoomActivationKeyPressed, userSelectionActive, connectionInProgress, noWheelClassName, lib: 'ember', ... })`. Destroy: `instance.destroy()` |
| `XYDrag` | `drag` modifier on each NodeWrapper element and on the NodesSelection rect | install: `XYDrag({ getStoreItems: () => store.dragItems(), onNodeMouseDown, onDragStart, onDrag, onDragStop })`; update: `instance.update({ domNode, nodeId, isSelectable, noDragClassName, handleSelector: node.dragHandle, nodeClickDistance })`; skipped when the node is not draggable |
| `XYHandle` | called from `<Handle>` event handlers (`onPointerDown`, click-connect `isValid`) | no instance; passes `getTransform`, `getFromHandle`, `updateConnection: c => store.connection = c`, `panBy`, `cancelConnection`, `onConnect...` |
| `XYResizer` | `resizer` modifier on each `NodeResizeControl` | `onChange` -> position/dimension changes through the store |
| `XYMinimap` | `minimap` modifier on the minimap `<svg>` | `getTransform`, `getViewScale`, `panZoom` |
| `updateNodeInternals`, `adoptUserNodes`, `updateAbsolutePositions`, `getNodesInside`, `fitViewport`, `getEdgePosition`, `getElevatedEdgeZIndex`, `createMarkerIds`, `getNodeToolbarTransform`, edge path fns, `NodeChangeset`/`EdgeChangeset` | store actions and getters | used as-is, never reimplemented |

Key presses: a `KeyPressTracker` (port of Vue `useKeyPress`, `{ current }` tracked) per key code, owned by the store, listening on `document` (and re-targeted for shadow roots via `getRootNode()`), for delete, selection, multi-selection, pan-activation and zoom-activation keys.

### 3.4 Node measurement and internals

Same model as React/Svelte/Vue: **one `ResizeObserver` per flow**, owned by `NodeRenderer`.

1. `NodeRenderer` renders `{{#each store.visibleNodeIds key="@identity" as |id|}}<NodeWrapper @id={{id}} @store={{store}} @resizeObserver={{ro}} />`.
2. `NodeWrapper` reads `store.nodeLookup.get(id)` (per-key tag: a drag of one node re-renders one wrapper). It renders `<div class="ember-flow__node ember-flow__node-{{type}} {{node.class}} selected? dragging? draggable? selectable? parent? nopan?" data-id={{id}} style="transform: translate(Xpx, Ypx); z-index; visibility: hidden|visible; pointer-events; width/height; {{node.style}}" tabindex role aria-describedby>` and invokes the node component with `NodeProps`. `visibility` is `hidden` until the node has dimensions (measured, explicit `width/height`, or `initialWidth/initialHeight`): the specs wait on `visibility: visible`.
3. `{{observeNode ro store id}}` modifier: `ro.observe(el)` on install, `unobserve` on destroy; on update (when `type`, `sourcePosition`, `targetPosition` or handle-relevant state changed) it calls `store.updateNodeInternals(new Map([[id, { id, nodeElement: el, force: true }]]))`.
4. The observer callback batches entries into one `store.updateNodeInternals(updates)` -> system `updateNodeInternals(updates, systemNodeLookup, systemParentLookup, domNode, nodeOrigin, nodeExtent, zIndexMode)` -> `syncLookups(updatedNodes)` -> dimension/position `NodeChangeset` emitted via `@onNodesChange` (controlled) or auto-applied (managed) -> queued `fitView` resolves once every node is initialized.
5. Handle bounds are read by system from `.ember-flow__handle` elements inside the node element, so `<Handle>` must render `class="ember-flow__handle ember-flow__handle-{{position}} {{type}} nodrag nopan connectable? connectingfrom? connectingto? valid?"`, `data-handleid`, `data-nodeid`, `data-handlepos`, `data-id="{{flowId}}-{{nodeId}}-{{handleId}}-{{type}}"`.
6. Pane size: a `ResizeObserver` + `window resize` in ZoomPane sets `store.width/height` (port of `useResizeHandler`, `@onError` on zero size).

Test integration: a `@ember/test-waiters` waiter is held from NodeWrapper insertion until its first measurement and for the duration of viewport transitions, so `await settled()` in QUnit means "measured and at rest".

### 3.5 fitView and viewport promises

Follow **React/Svelte**: `fitView()` sets `fitViewQueued`, stores one shared `fitViewResolver` (`Promise.withResolvers<boolean>()`), and re-commits nodes; a second `fitView` during a running transition reuses the same promise. Viewport helpers resolve `true` when the d3 transition ends and `false` when interrupted (scroll, a later `setViewport`, or cancellation before start). This is what `viewport.spec.ts` checks for non-Vue frameworks.

### 3.6 DOM skeleton (class names are contract)

```
div.ember-flow[.dark|.light]
├── div.ember-flow__renderer                         {{panZoom}}
│   └── div.ember-flow__pane[.draggable.dragging.selection]
│       ├── div.ember-flow__viewport.ember-flow__container   style="transform: translate(Xpx, Ypx) scale(Z)"
│       │   ├── div.ember-flow__edges   -> svg.ember-flow__edge-svg(style z-index) > g.ember-flow__edge[data-id][.selected.animated.selectable] > path.ember-flow__edge-path
│       │   ├── div.ember-flow__edgelabel-renderer
│       │   ├── svg.ember-flow__connectionline > g.ember-flow__connection > path.ember-flow__connection-path
│       │   ├── div.ember-flow__nodes  > div.ember-flow__node[data-id]
│       │   ├── div.ember-flow__nodesselection > div.ember-flow__nodesselection-rect
│       │   └── div.ember-flow__viewport-portal
│       └── div.ember-flow__selection.ember-flow__container     (user marquee)
├── {{yield}}  (Panel, Controls, MiniMap, Background ...)
├── div.ember-flow__panel.ember-flow__attribution
└── a11y: div#ember-flow__node-desc-{id}, div#ember-flow__edge-desc-{id}, div#ember-flow__aria-live-{id}[aria-live=assertive]
```

The viewport transform string must be exactly `translate(${x}px, ${y}px) scale(${zoom})` (parsed by `e2e/utils.ts`).

## 4. Spec-by-spec compatibility

Legend for "Ember behaves like": the branch Ember takes at each `FRAMEWORK === ...` conditional, simply because `FRAMEWORK` is `ember`. **No spec needs editing.** Test counts are `test(` occurrences.

| Spec (tests) | Routes needed in `examples/ember` | `FRAMEWORK` conditionals | Ember behaves like | Runs verbatim |
|---|---|---|---|---|
| `background` (2) | `/examples/backgrounds` (flows `flow-a`..`flow-d`, Background ids `"0"`, `"1"`) | L7 `skip(FRAMEWORK === 'svelte')` | react/vue: runs. Needs `offset`, half-gap centering, pattern id `pattern-flow-a0` | yes |
| `click-connect` (6) | `/tests/generic/pane/click-connect`, `/tests/generic/pane/click-connect-selection` | none (prefix only) | n/a. Needs handle class `source`, `console.log` from config callbacks, `__connection`, `__selection` | yes |
| `connection-hooks` (1) | `/tests/generic/nodes/connection-updates` (not built) | L6 `skip(FRAMEWORK !== 'react')` | svelte/vue: whole file skipped | yes (skipped) |
| `edges` (17) | `/tests/generic/edges/general`, `/tests/generic/edges/reconnect` | none | n/a. Needs flow id `"1"` (`url('#1__type=arrowclosed')`), `deleteKeyCode: 'd'`, `multiSelectionKeyCode: 's'`, z-index on the per-edge `<svg>` (0 / 1 subflow / 1000 selected) | yes |
| `intersection-origin` (1) | `/tests/generic/nodes/intersection-origin` | none | n/a. Needs `isNodeIntersecting`, `getIntersectingNodes` honoring `nodeOrigin` | yes |
| `measurement-race` (1) | `/examples/measurement-race` (not built) | L5 `skip(FRAMEWORK !== 'react')` | svelte/vue: skipped | yes (skipped) |
| `node-toolbar` (2) | `/tests/generic/node-toolbar/general` | none | n/a. `.ember-flow__node-toolbar[data-id]`, hidden until node selected | yes |
| `nodes-data-hooks` (2) | `/tests/generic/nodes/data-updates` (not built) | L6 `skip(FRAMEWORK !== 'react')` | svelte/vue: skipped | yes (skipped) |
| `nodes` (20) | `/tests/generic/nodes/general`, `/tests/generic/nodes/auto-pan` | L22, L25: svelte uses `.svelte-flow__selection` for both; others use `__nodesselection` and `__selection`. L52 `skip(FRAMEWORK !== 'react')` (hardcoded `.react-flow__nodesselection-rect`) | L22/L25: react/vue (two distinct elements). L52: skipped | yes (19 run, 1 skipped) |
| `pane` (12) | `/tests/generic/pane/general`, `/tests/generic/pane/non-defaults`, `/tests/generic/pane/activation-keys` | none (two tests skip on `browserName !== 'chromium'`, CDP touch) | n/a | yes |
| `parent-extent-autopan` (3) | `/tests/generic/nodes/parent-extent-autopan` | none | n/a | yes |
| `props` (3) | `/examples/color-mode` (`data-testid` `colormode-select`, `force-colormode-select`) | none | n/a. Vue-style: no `data-theme` on wrapper, `@forceColorMode` adds `.dark`/`.light`, `color-scheme` from CSS | yes |
| `reconnect-edge` (4) | none (pure function test) | none | n/a. Resolved by the `packages/system/...` shim | yes |
| `shadow-dom` (2) | `/examples/shadow-dom` (`data-testid="last-click"`, `nodeDragThreshold: 20`) | none | n/a. Flow rendered with `in-element` into a shadow root, CSS injected from `ember-xyflow/style.css?inline` | yes |
| `viewport` (6) | `/tests/generic/viewport/transitions` | L60 `skip(FRAMEWORK === 'vue')`, L74 `skip(FRAMEWORK !== 'vue')` | react/svelte: shared fitView promise ("fit view twice: ended"); the Vue-only test is skipped | yes (5 run, 1 skipped) |

Result: 15/15 specs run unmodified; 76 of 82 tests execute for `ember`, 6 are skipped by upstream's own conditions (4 in the three React-only files, 1 React-only selection test, 1 Vue-only fitView test).

The three React-only files cover behaviour Ember also has (connection add/remove callbacks, `useNodesData` updates, measurement ordering). They are covered by **QUnit** tests (section 4.2), not by patching specs. If we later want them in e2e, the upstream-style change is one line per file, `test.skip(FRAMEWORK !== 'react', ...)` -> `test.skip(!['react', 'ember'].includes(FRAMEWORK), ...)`, sent as a PR to xyflow and picked up by the next sync. Never as a local edit.

### 4.1 The generic-tests harness (`examples/ember/app/generic-tests`)

- Router: `this.route('generic-test', { path: '/tests/generic/*path' })`, plus `/examples/backgrounds`, `/examples/color-mode`, `/examples/shadow-dom`. All four render without app chrome.
- `configs = import.meta.glob('./**/*.ts', { eager: true, import: 'default' })`; lookup key `./${path}.ts`; 404 text otherwise (same as Vue's `GenericTests.vue`).
- `Flow.gts`: `position: fixed; inset: 0` container; `@tracked nodes/edges` seeded from the config; `<EmberFlow @id="1" @nodes @edges @onNodesChange @onEdgesChange @onConnect={{addEdge}} @options={{rest}}>` with optional `<Controls>`, `<Panel>`, `<MiniMap>`, `<Background>` when the config has the matching props object. The harness uses **controlled** mode so the change pipeline is what gets exercised.
- Configs to port from `examples/vue/src/generic-tests` (13 files): `edges/{general,reconnect}`, `nodes/{general,auto-pan,intersection-origin,parent-extent-autopan}`, `node-toolbar/general`, `pane/{general,non-defaults,activation-keys,click-connect,click-connect-selection}`, `viewport/transitions`. They are plain data; only `class: 'vue-flow__node-default'` -> `'ember-flow__node-default'` and the component imports change.
- Custom node components to port (4): `DragHandleNode`, `IntersectionOriginNode`, `ToolbarNode`, `ViewportTransitionsNode` as `.gts`.
- `declare global { interface FlowConfig { flowProps?: EmberFlowOptions & { nodes: Node[]; edges: Edge[] }; panelProps?; backgroundProps?; controlsProps?; minimapProps? } }`.

### 4.2 QUnit rendering tests (`packages/ember-flow/tests`)

**Decision: yes, but only for the Ember-specific surface.** Pointer gestures stay in Playwright. `packages/system/src/utils/*.test.ts` (vitest: `connections`, `graph`) are **not** ported: they test a dependency we consume from npm unmodified.

| Area | What is asserted |
|---|---|
| Args | each arg group reaches the DOM/store; `@options` vs explicit precedence; arg change re-syncs (minZoom, nodesDraggable, nodeTypes swap) |
| Controlled / managed | `@onNodesChange` receives a `NodeChangeset`; `applyTo` round trip; managed mode auto-applies; `@onNodesUpdate` |
| Custom nodes / edges | args passed (`@data`, `@selected`, ...), template-only and class components, unknown type fallback + `onError` |
| Context | hooks throw a clear error outside a flow; `<EmberFlowProvider>` shares one store; two flows on a page are isolated; context crosses `in-element` |
| Hooks | `useNodesData` identity stable on unrelated change; `useNodeConnections` `onConnect`/`onDisconnect` including last connection removed (port of `connection-hooks.spec`); data updates (port of `nodes-data-hooks.spec`); `useConnection`, `useNodesInitialized` |
| Measurement | nodes become visible after measure; a node added during measurement is not lost (port of `measurement-race.spec`) |
| Teardown | `panZoom.destroy` called, observers disconnected, key listeners removed, no leaked waiters |
| Types | Glint: `NodeComponent<N>`, `EmberFlowSignature<N, E>` generics, `expectTypeOf` on hook returns |

The test page gives `#ember-testing` a fixed 800x600 size with no scale transform so system's `getBoundingClientRect` math is 1:1.

## 5. CSS

**Decision: same pipeline and same file names as upstream.**

- Sources: `packages/ember-flow/src/styles/style.css` and `base.css`, each `@import '@xyflow/system/src/styles/{init,style|base,node-resizer}.css' layer(xyflow);` plus an `@layer xyflow` block with the Ember-owned root rule (`.xy-flow { width: 100%; height: 100%; overflow: hidden; position: relative; z-index: 0 }`) and the edge-text fills (copied from `packages/vue/src/styles`).
- Build: `postcss` with `postcss-import`, `postcss-nested`, `postcss-combine-duplicated-selectors`, `postcss-rename` (`className.replace('xy', 'ember')`), `autoprefixer`, `cssnano` in production. Script `css` runs before rollup; output `dist/style.css`, `dist/base.css`. The blueprint's `"./*.css": "./dist/*.css"` export already serves them.
- Result: every class is `ember-flow__*` / `.ember-flow`; CSS variables remain `--xy-*`, so upstream theming docs apply unchanged.
- Consumers: `import 'ember-xyflow/style.css'` (full default theme) or `import 'ember-xyflow/base.css'` (structural only). Components never import CSS themselves (keeps Shadow DOM and custom-theme use cases clean). A dev-mode warning fires when the stylesheet is not loaded (port of Vue's `useStylesLoadedWarning`).
- `xy-theme.css` is not shipped in v0.1 (docs-site theme only upstream).
- `lib: 'ember'` is passed to `XYPanZoom` and `XYHandle`, which build selectors such as `.${lib}-flow__handle` from it.

## 6. Milestones

Each milestone ends with: listed specs green in chromium locally, QUnit for the new surface, `pnpm lint` clean. "Green" counts upstream-skipped tests as passing.

| # | Scope | Specs that go green | Status |
|---|---|---|---|
| **M0** Foundations | Monorepo move; `sync-xyflow-tests.mjs` + `UPSTREAM.json`; `examples/ember` app with router, harness shell and 13 configs ported as data; Playwright config; CSS pipeline producing `dist/style.css`; CI (lint, QUnit, e2e, `sync --check`). Spikes: S1 context library on 7.4.2 + strict resolver (R1); S2 `in-element` from inside `<svg>` to an HTML target (R3); S3 `ember-source` floor for `@ember/reactive/collections` (R4); S4 a gjs component importing `ember-xyflow` mounted by `renderComponent` inside VitePress (R11) | `reconnect-edge` (4). Also trivially: `connection-hooks`, `measurement-race`, `nodes-data-hooks` (all skipped) | done |
| **M1** Pane and viewport | `FlowStore` (state, sync modifier, key presses), `<EmberFlow>` shell, ZoomPane + `panZoom` modifier, Pane, Viewport, pane resize, viewport helpers with promise semantics, `@onMove*`, `@defaultViewport`, activation keys | `pane`: pan, scroll-zoom, minZoom, maxZoom, panOnScroll, initialViewport, activation keys (7 of 12) | done |
| **M2** Nodes | commit layer + lookups, NodeRenderer, NodeWrapper, measurement, built-in node types, `<Handle>` (render + bounds only), `drag` modifier, click select, `selectNodesOnDrag`, auto-pan on drag, parent extent, fitView on init + queued fitView, a11y descriptions + aria-live + keyboard move, delete key, hidden/class/style, `useEmberFlow`, `useNodeId`, intersection helpers, color mode | `props`, `shadow-dom`, `intersection-origin`, `parent-extent-autopan`, `viewport`; `nodes`: selection-by-click, dragging, drag handle, auto-pan stop, keyboard, hidden/classes/styles; `pane` autoPanOnNodeDrag | done |
| **M3** Edges | EdgeRenderer, EdgeWrapper, built-in edge types, `BaseEdge`, `EdgeText`, markers (`createMarkerIds`), z-index/elevation, edge select / multi-select / delete, `interactionWidth`, aria-label, `onlyRenderVisibleElements`, `<EdgeLabelRenderer>` | `edges` (17); `nodes` "deleting a node and its edges" | done (`onlyRenderVisibleElements` is stored, not applied yet) |
| **M4** Connections and selection | XYHandle drag-connect + click-connect, ConnectionLine (+ custom), `isValidConnection`, `connectionMode`, reconnect anchors, user marquee, `selectionOnDrag`, NodesSelection (+ its drag), multi-selection, touch pan vs selection | `click-connect` (6); `nodes` complete (20); `pane` complete (12) | done |
| **M5** Plugins | `Background`, `Controls`, `MiniMap`, `Panel`, `NodeToolbar`, `NodeResizer`, `EdgeToolbar`, `ViewportPortal`, Attribution | `background` (2), `node-toolbar` (2) -> **all 15 specs green** | done (Attribution not ported) |
| **M6** Hooks, provider, hardening | full hook table (2.3), `<EmberFlowProvider>`, `<FlowContext>`, `onSelectionChange`, `onBeforeDelete`, `onError` codes, QUnit ports of the three React-only specs, firefox + webkit green in CI, perf pass on the stress example (1k nodes drag at 60fps) | all specs x 3 browsers | done: hook table, `<EmberFlowProvider>`, `onSelectionChange`, `onBeforeDelete`, `onInit` / `onNodesInitialized`, controlled `@viewport`, `onlyRenderVisibleElements`, QUnit ports (they caught a re-measurement bug), all specs on 3 browsers. Perf pass: one render per controlled change (was two); 60fps at 625 nodes, like React Flow. At 1k nodes, a pan/zoom fast path (untracked live transform during user gestures, committed at gesture end) gives 57–60fps; one modifier per node, handle and edge element (attributes set imperatively) plus direct path drawing for built-in edge types brings drag to 56–60fps, like React (docs/guide/testing.md#performance). `<FlowContext>`, and the `onError` codes React Flow emits (003, 004, 005, 008, 009, 010, 011, 015, 016) |
| **M7** Docs | VitePress site (section 7), examples ported, deployed | none | done: guide, API and live demos; deploys once GitHub Pages is enabled |
| **M8** Release 0.1.0 | README, publint, try scenarios (6.8 LTS, 6.12 LTS, latest, beta, alpha), release-plan, npm publish, upstream PR proposing `ember` in the README/test matrix | none | in progress: README, try scenarios in CI, release-plan workflows, RELEASE.md. Left for the maintainer: npm trusted publishing, the first publish, the upstream PR |

Order inside a milestone: store action -> private component -> generic-test route -> spec. Do not start a milestone with red specs from the previous one.

## 7. Docs

**Decision (user, 2026-12-07): VitePress 1.6 (stable) with live demos mounted through Ember's public `renderComponent` (`@ember/renderer`).** Supersedes the earlier Docfy proposal. `renderComponent` is a small public API: no Ember app, router or resolver is needed to show a component, so the "bridge" is one Vue component.

- **`docs/`** workspace package: VitePress site. Its `vite` config adds `@embroider/vite`'s `ember()` plugin and the Babel template-compilation chain, scoped (`include`) to `docs/demos/**/*.{gjs,gts}`, so Vue keeps `.vue`/`.md` and Ember compiles only demo files.
- **`<EmberDemo :component="..." />`** (`docs/.vitepress/theme/EmberDemo.vue`): on `onMounted`, `renderComponent(component, { into: el, owner })`; on `onBeforeUnmount`, the returned result's `destroy()`. Client-only (`<ClientOnly>`), since flows need `ResizeObserver`. The `owner` is one shared minimal owner created lazily (needed for services; `setupEmberFlow()` runs once there).
- **Source display:** each demo is `docs/demos/<name>.gjs`; the page shows it live via `<EmberDemo>` and as highlighted source via VitePress's `<<< @/demos/<name>.gjs` snippet import, so shown code is the code that runs.
- **Shared examples:** larger examples live once in `examples/ember/app/examples/<name>/` (Playwright-tested) and are imported by demos through the `ember-examples` workspace package.
- **Deploy:** static `vitepress build`, GitHub Pages.

| Section | Pages |
|---|---|
| Getting started | Installation (`pnpm add ember-xyflow`, `setupEmberFlow()`, CSS import), Quickstart (a 30-line flow), Migrating from React Flow (prop -> arg, hook -> function table) |
| Concepts | Nodes and edges are immutable data; controlled vs managed; the viewport; custom nodes; custom edges; handles and connections; sub-flows; theming (`--xy-*` variables, color mode); accessibility; TypeScript and Glint |
| API reference | `<EmberFlow>` args (grouped as in reactflow.dev), components (one page each), hooks, `EmberFlowInstance`, utils re-exported from system, types |
| Examples | Overview, custom node, custom edge, drag handle, validation, node toolbar, node resizer, sub-flows, drag and drop, save/restore, layouting (dagre), minimap, backgrounds, color mode, stress |

API tables are hand-written in v0.1; generating them from `declarations/` is post-0.1.

## 8. Risks and open questions

| # | Risk | Mitigation / decision point |
|---|---|---|
| R1 | `ember-provide-consume-context` patches private Glimmer VM opcodes and needs an initializer; double-installing (our `setupEmberFlow()` plus a classic app's auto initializer) may double-push the context stack; a future Ember minor may break it | Spike S1 in M0 on 7.4.2 with the strict resolver and with a compat build. If double-install misbehaves, `setupEmberFlow()` detects the library's own initializer instead of calling it, and we upstream an idempotency guard. **Fallback** (contained in `context.ts`, no public API change): DOM-ancestry context: wrappers register `WeakMap<Element, ctx>`, hooks take `ctx` and resolve lazily from the component's first element; portals register their target. Decide at the end of M0 |
| R2 | Backtracking-rerender assertions if any store write slips into render | Rule in 3.1; a dev-only `store.assertNotRendering()` guard in every action; QUnit runs with Ember's assertions on |
| R3 | `in-element` invoked from inside the edge `<svg>` (EdgeLabelRenderer) may create children in the SVG namespace | Spike S2. Fallback is Vue's own trick: wrap the portal in `<svg><foreignObject>` or render labels from an HTML-side registry driven by the store |
| R4 | `@ember/reactive/collections` may not exist in the oldest version we want to claim | Spike S3; the floor is the first `ember-source` exporting `trackedMap`. No `tracked-built-ins` fallback: one code path |
| R5 | Glimmer per-frame cost: pan writes `store.viewport` 60x/s and edges/background/minimap consume it | Only the viewport `style` and Background pattern attrs depend on it by default; edges read node positions, not the viewport, unless `onlyRenderVisibleElements`. Measured in M6: the cost is not the viewport readers but Glimmer revalidating every binding after any write (about 80 tags per node or edge), so pan costs as much as drag. Done: during user pan/zoom gestures the transform is untracked (`FlowStore#liveTransform`), overlays update through the `live-transform` modifier, and the tracked transform commits at gesture end; it falls back to tracked writes when a `useViewport` reader exists or `onlyRenderVisibleElements` is on. Done for drag too: node, Handle and edge elements bind their attributes through one modifier each (`utils/attrs.ts`), so each element is one tag, and built-in edge types skip the BezierEdge > BaseEdge component layers (about 320k to 137k tag checks per drag frame at 1k nodes) |
| R6 | `reconnect-edge.spec` shim imports ESM-only `@xyflow/system` from Playwright's CJS-transpiled test context | Node 22.12+ supports `require(esm)` (local is 22.23). If CI differs, set `"type": "module"` in our `tests/playwright/package.json` (not a vendored file) |
| R7 | `@xyflow/system` CSS is in the tarball but not in `exports`; a future release could drop `src/` | Imported by path through `postcss-import` at build time only; pin `^1.0.1`; the sync script checks the files exist. Fallback: vendor the five CSS files alongside the specs |
| R8 | Upstream specs change (new routes, new conditionals) | Sync is manual and pinned; the script prints the Vue example diff; a monthly scheduled CI job runs the sync against `main` and opens an issue on failure |
| R9 | Shadow DOM: key listeners and `elementFromPoint` must use the flow's root node | Use system's `getHostForElement` (`utils/dom.ts`); covered by `shadow-dom.spec` and a QUnit test |
| R10 | Firefox/webkit flakiness in gesture specs under Glimmer's async render | Store writes from pointer events are synchronous; DOM updates land in the same run loop. Specs already poll; investigate per failure rather than adding waits |
| R11 | `@embroider/vite`'s `ember()` plugin assumes it runs in an Ember app/addon package; inside VitePress it may fight Vue's plugin or its resolver | Spike S4. Give `docs/package.json` the `ember-addon` v2 app metadata so the resolver accepts it and scope the plugin to `demos/`. Fallback: build demos as a v2 addon package (`docs/demos` with rollup, like `packages/ember-flow`) and import its compiled `dist/` from VitePress, which then needs no Ember plugin at all |

Open questions (do not block M0-M2):

1. Name: decided. npm refused `ember-flow` (too similar to `emberflow`), so the package is `ember-xyflow`; the brand and component stay Ember Flow / `<EmberFlow>`. `@xyflow/ember` can still be raised with upstream.
2. Should `@onNodesUpdate` (managed-mode write-back) exist, or should managed-mode users read only through the instance? Proposed: keep it, it is the nearest thing to `v-model`.
3. SSR/FastBoot: out of scope for 0.1 (no `ResizeObserver` path, `initialWidth/initialHeight` rendering is kept so it can be added later).
4. Attribution/pro options: mirror upstream (`@proOptions={{hash hideAttribution=true}}`) and its licensing note in the README.
5. Classic (non-strict, hbs) app ergonomics: no template registry or app re-exports in 0.1. Revisit if requested.
