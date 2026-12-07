# Getting started

Ember Flow renders interactive node graphs in Ember: a pannable, zoomable canvas of nodes connected by edges. It is a port of [React Flow](https://reactflow.dev) built on the same core, [`@xyflow/system`](https://www.npmjs.com/package/@xyflow/system), so React Flow's concepts and prop names carry over.

::: warning Pre-release
Ember Flow is not on npm yet. What works today: pan and zoom, the viewport helpers, node rendering and measurement, built-in and custom nodes, handles, and edges. **Dragging, selection, connecting, edge labels and markers, and the plugin components (`Background`, `Controls`, `MiniMap`, ...) are coming soon.** This site documents only what is built.
:::

## Requirements

- `ember-source` 6.8 or newer (Ember Flow uses `@ember/reactive/collections`)
- `@glimmer/component` 2 or newer
- An Embroider + Vite app with template-tag components (`.gjs` / `.gts`)

## Install

```sh
pnpm add ember-flow
```

Then import the stylesheet once, for example in `app/app.ts`:

```ts
import 'ember-flow/style.css';
```

`ember-flow/base.css` is the minimal alternative: only the styles the flow needs to work, no theme.

Ember Flow uses component context internally (for `<Handle>` and custom nodes). Importing anything from `ember-flow` installs it, so there is no setup step. If you load Ember Flow lazily and render a flow from code that has not imported it yet, call `setupEmberFlow()` first:

```ts
import { setupEmberFlow } from 'ember-flow';

setupEmberFlow(); // idempotent
```

## Your first flow

A flow needs nodes, edges, and a container with a size: `<EmberFlow>` fills its parent.

<<< @/demos/basic.gts

<EmberDemo name="basic" />

Each node needs an `id`, a `position` and `data`. `type` picks the node component: `input`, `default`, `output` and `group` are built in, and the built-ins show `data.label`. Each edge needs an `id`, a `source` and a `target` node id; its `type` picks the path: `default` (bezier), `straight`, `step` and `smoothstep`.

<code v-pre>@fitView={{true}}</code> zooms and pans so every node is visible once the nodes have been measured.

## Controlled flows

The flow above is _managed_: `<EmberFlow>` copies `@nodes` into its own store and applies its own changes. Pass `@onNodesChange` as well and the flow becomes _controlled_: it proposes changes and you decide what to keep, as in React Flow.

<<< @/demos/controlled.gts

<EmberDemo name="controlled" />

The changes arrive as a `NodeChangeset` from `@xyflow/system`. Apply it with `applyNodeChanges(nodes, changes)` or `changes.applyTo(nodes)`; both return a new array. Today the flow proposes `dimensions` changes (when nodes are measured); `position`, `select` and `remove` changes come with dragging, selection and the delete key.

Nodes and edges are immutable data: to change one, create a new object and a new array. `@edges` with `@onEdgesChange` works the same way (`applyEdgeChanges`, `EdgeChangeset`).

The block yields the flow's [`FlowStore`](/api/store), which has the viewport helpers (`fitView`, `zoomIn`, `setCenter`, ...). Block content renders inside the flow's root element, on top of the canvas, and does not pan or zoom.

## Options as one object

Every arg can also be passed inside `@options`. Explicit args win over `@options`. This is handy for config-driven flows (the vendored test harness uses it).

<<< @/demos/options.gts

<EmberDemo name="options" height="280px" />

See [`<EmberFlow>`](/api/ember-flow) for every arg.

## Next

- [Concepts](/guide/concepts): the store, context, controlled vs managed.
- [Custom nodes](/guide/custom-nodes): your own node components and handles.
