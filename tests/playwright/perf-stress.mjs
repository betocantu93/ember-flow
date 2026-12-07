#!/usr/bin/env node
/**
 * Frame times on the stress example (examples/ember /examples/stress), in the spirit of xyflow's
 * Stress example FrameRecorder: events are dispatched once per frame and the gap between
 * animation frames is recorded. A frame budget of 16.7ms is 60fps.
 *
 *   pnpm --filter ember-examples build && pnpm --filter ember-examples exec vite preview --port 4300
 *   node tests/playwright/perf-stress.mjs http://localhost:4300 [n=32] [--visible]
 *
 * n x n nodes (32 -> 1024). --visible turns on onlyRenderVisibleElements.
 */
import { chromium } from '@playwright/test';

const base = process.argv[2] ?? 'http://localhost:4300';
const n = Number(process.argv.find((a) => a.startsWith('n='))?.slice(2) ?? 32);
const visible = process.argv.includes('--visible');
// --react: run against xyflow's own React Stress example (25 x 25) served at `base`, as a baseline
const react = process.argv.includes('--react');
const prefix = react ? 'react-flow' : 'ember-flow';
const executablePath = process.env.PLAYWRIGHT_CHROMIUM_PATH;

const browser = await chromium.launch(executablePath ? { executablePath } : {});
const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
page.on('pageerror', (e) => console.error('page error:', e.message));
const t0 = Date.now();
await page.goto(react ? `${base}/examples/stress` : `${base}/examples/stress?n=${n}${visible ? '&visible' : ''}`);
await page.waitForFunction((prefix) => {
  const nodes = document.querySelectorAll(`.${prefix}__node`);
  return nodes.length > 0 && [...nodes].every((el) => getComputedStyle(el).visibility === 'visible');
}, prefix, { timeout: 60_000 });
const initialRender = Date.now() - t0;
const counts = await page.evaluate((prefix) => ({
  nodes: document.querySelectorAll(`.${prefix}__node`).length,
  edges: document.querySelectorAll(`.${prefix}__edge`).length,
}), prefix);

/** Runs `step(i)` once per frame for `frames` frames inside the page; returns rAF gaps. */
async function record(kind) {
  return page.evaluate(async ([kind, prefix]) => {
    const nextFrame = () => new Promise((r) => requestAnimationFrame(r));
    const node = document.querySelector(`.${prefix}__node[data-id="18"]`) ?? document.querySelector(`.${prefix}__node`);
    const pane = document.querySelector(`.${prefix}__pane`);
    const target = kind === 'drag' ? node : pane;
    const rect = target.getBoundingClientRect();
    const start = kind === 'drag'
      ? { x: rect.x + rect.width / 2, y: rect.y + rect.height / 2 }
      : { x: rect.x + 5, y: rect.y + rect.height - 5 };
    const opts = (x, y) => ({ bubbles: true, cancelable: true, view: window, button: 0, buttons: 1, clientX: x, clientY: y, screenX: x, screenY: y });
    const gaps = [];
    if (kind === 'zoom') {
      let last = await nextFrame();
      for (let i = 0; i < 40; i++) {
        pane.dispatchEvent(new WheelEvent('wheel', { ...opts(640, 400), deltaY: i < 20 ? -40 : 40 }));
        const now = await nextFrame();
        gaps.push(now - last);
        last = now;
      }
      return gaps;
    }
    target.dispatchEvent(new MouseEvent('mousedown', opts(start.x, start.y)));
    let last = await nextFrame();
    let x = start.x;
    for (let i = 0; i < 60; i++) {
      x += i < 30 ? -5 : 5;
      window.dispatchEvent(new MouseEvent('mousemove', opts(x, start.y)));
      const now = await nextFrame();
      gaps.push(now - last);
      last = now;
    }
    window.dispatchEvent(new MouseEvent('mouseup', opts(x, start.y)));
    await nextFrame();
    return gaps;
  }, [kind, prefix]);
}

const summary = (gaps) => {
  const sorted = [...gaps].sort((a, b) => a - b);
  const mean = gaps.reduce((a, b) => a + b, 0) / gaps.length;
  const p95 = sorted[Math.floor(sorted.length * 0.95)];
  const dropped = gaps.filter((g) => g > 20).length;
  return `mean ${mean.toFixed(1)}ms (${(1000 / mean).toFixed(0)} fps), p95 ${p95.toFixed(1)}ms, ${dropped}/${gaps.length} frames over 20ms`;
};

await record('drag'); // warm-up
console.log(`${react ? 'React Flow ' : ''}stress n=${react ? 25 : n}${visible ? ' (onlyRenderVisibleElements)' : ''}: ${counts.nodes} nodes / ${counts.edges} edges in the DOM, first render + measure ${initialRender}ms`);
for (const kind of ['drag', 'pan', 'zoom']) console.log(`  ${kind.padEnd(4)} ${summary(await record(kind))}`);
await browser.close();
