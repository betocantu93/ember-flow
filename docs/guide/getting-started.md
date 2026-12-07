# Getting started

Ember Flow renders interactive node graphs in Ember: a pannable, zoomable canvas of nodes connected by edges. It is a port of [React Flow](https://reactflow.dev) built on the same core, [`@xyflow/system`](https://www.npmjs.com/package/@xyflow/system), so React Flow's concepts and prop names carry over.

::: info Early release
Ember Flow is on npm as [`ember-xyflow`](https://www.npmjs.com/package/ember-xyflow), version 0.x: the API follows React Flow's and may still change before 1.0.
:::

## Requirements

- `ember-source` 6.8 or newer (Ember Flow uses `@ember/reactive/collections`)
- `@glimmer/component` 2 or newer
- An Embroider + Vite app with template-tag components (`.gjs` / `.gts`)

The examples on this site use the template keywords built into Ember 7.1 and later: `on`, `fn`, `hash`, `array`, `eq`, `neq`, `and`, `or`, `not`, `gt`, `gte`, `lt`, `lte` and `element` work without an import. On Ember 6.8 to 7.0, import them yourself: `on` from `@ember/modifier`; `fn`, `hash` and `array` from `@ember/helper`; `eq`, `not` and the other comparisons from [ember-truth-helpers](https://github.com/jmurphyau/ember-truth-helpers) (`@ember/helper` only has them from 7.1).

## Install

```sh
pnpm add ember-xyflow
```

Then import the stylesheet once, for example in `app/app.ts`:

```ts
import 'ember-xyflow/style.css';
```

`ember-xyflow/base.css` is the minimal alternative: only the styles the flow needs to work, no theme.

Ember Flow uses component context internally (for `<Handle>` and custom nodes). Importing anything from `ember-xyflow` installs it, so there is no setup step. If you load Ember Flow lazily and render a flow from code that has not imported it yet, call `setupEmberFlow()` first:

```ts
import { setupEmberFlow } from 'ember-xyflow';

setupEmberFlow(); // idempotent
```

## Your first flow

A flow needs nodes, edges, and a container with a size: `<EmberFlow>` fills its parent.

<<< @/demos/basic.gts

<EmberDemo name="basic" />

Each node needs an `id`, a `position` and `data`. `type` picks the node component: `input`, `default`, `output` and `group` are built in, and the built-ins show `data.label`. Each edge needs an `id`, a `source` and a `target` node id; its `type` picks the path: `default` (bezier), `straight`, `step`, `smoothstep` and `simplebezier` (see [Edges](/guide/edges)).

The flow is interactive out of the box: drag nodes, click to select, `Backspace` to delete the selection, drag from a handle to connect. In a managed flow like this one the store applies those changes itself.

<code v-pre>@fitView={{true}}</code> zooms and pans so every node is visible once the nodes have been measured.

## Controlled flows

The flow above is _managed_: `<EmberFlow>` copies `@nodes` into its own store and applies its own changes. Pass `@onNodesChange` as well and the flow becomes _controlled_: it proposes changes and you decide what to keep, as in React Flow.

<<< @/demos/controlled.gts

<EmberDemo name="controlled" />

The changes arrive as a `NodeChangeset` from `@xyflow/system`. Apply it with `applyNodeChanges(nodes, changes)` or `changes.applyTo(nodes)`; both return a new array. The flow proposes `dimensions` changes when nodes are measured, `position` changes while dragging, `select` changes on selection and `remove` changes on delete. If you don't apply them, nodes don't move.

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
- [Interaction](/guide/interaction): dragging, selection, deleting, keyboard.
- [Edges](/guide/edges) and [Connections](/guide/connections): edge types, labels, markers, handles, validation.
- [Hooks](/guide/hooks): reach the flow from inside nodes, edges and plugins.
- [Plugins](/guide/plugins): `Background`, `Controls`, `MiniMap`, toolbars, `NodeResizer`.
