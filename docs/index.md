---
layout: home

hero:
  name: Ember Flow
  text: Node-based UIs for Ember
  tagline: A port of xyflow (React Flow) to Ember, built on @xyflow/system. Same concepts, same prop names, same end-to-end test suite.
  actions:
    - theme: brand
      text: Get started
      link: /guide/getting-started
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

## Live

This is a real Ember component, rendered into the page with `renderComponent`. Scroll to zoom, drag the background to pan.

<EmberDemo name="basic" height="360px" />

</div>
