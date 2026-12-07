import { chromium } from '@playwright/test';
const [base = 'http://localhost:4300', n = '32'] = process.argv.slice(2);
const names = (process.env.FNS ?? 'renderRoots,applyOptions,commitNodes,syncLookups,triggerNodeChanges,updateNodePositions,modify,updateNodeInternals,onNodesChange').split(',');
const browser = await chromium.launch({ executablePath: process.env.PLAYWRIGHT_CHROMIUM_PATH });
const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
await page.goto(`${base}/examples/stress?n=${n}`);
await page.waitForFunction(() => { const ns = document.querySelectorAll('.ember-flow__node'); return ns.length && [...ns].every((e) => e.style.visibility === 'visible'); }, null, { timeout: 60000 });
const cdp = await page.context().newCDPSession(page);
await cdp.send('Profiler.enable');
await cdp.send('Profiler.startPreciseCoverage', { callCount: true, detailed: false });
await cdp.send('Profiler.takePreciseCoverage'); // reset
const FRAMES = 20;
await page.evaluate(async (FRAMES) => {
  const nextFrame = () => new Promise((r) => requestAnimationFrame(r));
  const target = document.querySelector('.ember-flow__node[data-id="18"]');
  const rect = target.getBoundingClientRect();
  const sx = rect.x + rect.width / 2, sy = rect.y + rect.height / 2;
  const o = (x, y) => ({ bubbles: true, cancelable: true, view: window, button: 0, buttons: 1, clientX: x, clientY: y, screenX: x, screenY: y });
  target.dispatchEvent(new MouseEvent('mousedown', o(sx, sy)));
  await nextFrame();
  window.dispatchEvent(new MouseEvent('mousemove', o(sx - 5, sy)));
  await nextFrame(); await nextFrame();
  window.__start = true;
}, FRAMES);
await cdp.send('Profiler.takePreciseCoverage'); // reset after drag start
await page.evaluate(async (FRAMES) => {
  const nextFrame = () => new Promise((r) => requestAnimationFrame(r));
  const target = document.querySelector('.ember-flow__node[data-id="18"]');
  const rect = target.getBoundingClientRect();
  let x = rect.x + rect.width / 2; const sy = rect.y + rect.height / 2;
  const o = (x, y) => ({ bubbles: true, cancelable: true, view: window, button: 0, buttons: 1, clientX: x, clientY: y, screenX: x, screenY: y });
  for (let i = 0; i < FRAMES; i++) { x -= 5; window.dispatchEvent(new MouseEvent('mousemove', o(x, sy))); await nextFrame(); }
}, FRAMES);
const { result } = await cdp.send('Profiler.takePreciseCoverage');
const counts = new Map();
for (const script of result) for (const fn of script.functions) {
  if (names.includes(fn.functionName)) counts.set(fn.functionName, (counts.get(fn.functionName) ?? 0) + fn.ranges[0].count);
}
for (const name of names) console.log(name.padEnd(22), ((counts.get(name) ?? 0) / FRAMES).toFixed(1), 'per frame');
await browser.close();
