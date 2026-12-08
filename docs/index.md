---
layout: home

hero:
  name: Ember Flow
  text: Node-based UIs for Ember
  tagline: "A port of xyflow (React Flow) to Ember, built on @xyflow/system. Same concepts, same prop names, same end-to-end test suite. pnpm add ember-xyflow"
  image:
    light: /hero-light.webp
    dark: /hero-dark.webp
    alt: A workflow built with ember-xyflow, running, with step nodes, animated edges and zoom controls
  actions:
    - theme: brand
      text: Get started
      link: /guide/getting-started
    - theme: alt
      text: Examples
      link: /examples/
    - theme: alt
      text: API reference
      link: /api/ember-flow

features:
  - title: React Flow's API, Ember's idioms
    details: Args are React Flow's prop names (@nodes, @fitView, @onNodesChange). Custom nodes are plain Glimmer components. Template tag (.gjs/.gts) only.
  - title: Built on @xyflow/system
    details: Pan and zoom, edge paths, node measurement and change sets come from the same framework-agnostic core that powers React Flow and Svelte Flow.
  - title: Tested against xyflow's own suite
    details: The upstream Playwright specs are vendored byte-for-byte and run against Ember Flow on Chromium, Firefox and WebKit.
---

<div class="vp-doc" style="margin-top: 48px">

## Try it

This flow is a real Ember component, rendered into the page with `renderComponent`: drag the steps, press Run.

<HeroDemo />

## Examples

Each a single `.gts` file with its source:

<div class="examples-grid">
  <a class="examples-card" href="./examples/workflow-editor">
    <strong>Workflow editor</strong>
    <span>Drag steps from a palette, wire them up, MiniMap and Controls.</span>
  </a>
  <a class="examples-card" href="./examples/computing">
    <strong>Computing flow</strong>
    <span>Values flow through operators and recompute as you rewire.</span>
  </a>
  <a class="examples-card" href="./examples/mind-map">
    <strong>Mind map</strong>
    <span>Drop a connection on empty canvas to grow the map.</span>
  </a>
  <a class="examples-card" href="./examples/stress">
    <strong>1,000 nodes</strong>
    <span>Smooth pan and zoom on xyflow's stress test.</span>
  </a>
</div>

</div>
