import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { EmberFlow, useViewport, type Node } from '#src/index.ts';
import type { FlowStore } from '#src/store/flow-store.ts';
import 'ember-xyflow/style.css';

const nodes: Node[] = [{ id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } }];

const measured = () =>
  waitUntil(() => [...document.querySelectorAll<HTMLElement>('.ember-flow__node')].every((n) => n.style.visibility === 'visible'));

function mouse(target: EventTarget, type: string, x: number, y: number) {
  target.dispatchEvent(
    new MouseEvent(type, { bubbles: true, cancelable: true, view: window, clientX: x, clientY: y, button: 0, buttons: type === 'mouseup' ? 0 : 1 }),
  );
}

/** Drags the pane, returning between the moves and the release so the test can look mid-gesture. */
function startPanDrag() {
  const pane = document.querySelector<HTMLElement>('.ember-flow__pane')!;
  const rect = pane.getBoundingClientRect();
  const x = rect.left + 400;
  const y = rect.top + 400;
  mouse(pane, 'mousedown', x, y);
  for (let step = 1; step <= 5; step++) mouse(window, 'mousemove', x + step * 10, y + step * 6);
  return () => mouse(window, 'mouseup', x + 50, y + 30);
}

const viewportStyle = () => document.querySelector<HTMLElement>('.ember-flow__viewport')!.style.transform;

class ViewportReader extends Component {
  viewport = useViewport(this);
  <template><output id="zoom-reader">{{this.viewport.current.x}}</output></template>
}

module('Integration | viewport fast path', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    const testing = document.querySelector<HTMLElement>('#ember-testing')!;
    testing.style.width = '800px';
    testing.style.height = '600px';
  });

  test('a pan gesture moves the viewport without tracked writes, then commits', async function (assert) {
    let flow!: FlowStore;
    const onInit = (store: FlowStore) => (flow = store);
    await render(<template><EmberFlow @nodes={{nodes}} @onInit={{onInit}} /></template>);
    await measured();

    const before = flow.transform;
    const release = startPanDrag();

    assert.deepEqual(flow.transform, before, 'the tracked transform stays put during the gesture');
    assert.deepEqual(flow.liveTransform.slice(0, 2), [before[0] + 50, before[1] + 30], 'the live transform follows the pointer');
    assert.strictEqual(
      viewportStyle(),
      `translate(${before[0] + 50}px, ${before[1] + 30}px) scale(${before[2]})`,
      'the viewport element is updated imperatively',
    );
    assert.deepEqual(flow.getViewport(), { x: before[0] + 50, y: before[1] + 30, zoom: before[2] }, 'getViewport sees the live value');

    release();
    await settled();
    assert.deepEqual(flow.transform, [before[0] + 50, before[1] + 30, before[2]], 'the gesture end commits the tracked transform');
    assert.strictEqual(viewportStyle(), `translate(${before[0] + 50}px, ${before[1] + 30}px) scale(${before[2]})`);
  });

  test('a useViewport reader keeps every pan step tracked', async function (assert) {
    let flow!: FlowStore;
    const onInit = (store: FlowStore) => (flow = store);
    await render(
      <template>
        <EmberFlow @nodes={{nodes}} @onInit={{onInit}}>
          <ViewportReader />
        </EmberFlow>
      </template>,
    );
    await measured();

    const before = flow.transform;
    const release = startPanDrag();
    assert.deepEqual(flow.transform.slice(0, 2), [before[0] + 50, before[1] + 30], 'the tracked transform moves with the pointer');
    await settled();
    assert.dom('#zoom-reader').hasText(String(before[0] + 50), 'the reader re-renders mid-gesture');
    release();
    await settled();
  });

  test('programmatic viewport changes stay on the tracked path', async function (assert) {
    let flow!: FlowStore;
    const onInit = (store: FlowStore) => (flow = store);
    await render(<template><EmberFlow @nodes={{nodes}} @onInit={{onInit}} /></template>);
    await measured();

    await flow.setViewport({ x: 12, y: 34, zoom: 1.5 });
    await settled();
    assert.deepEqual(flow.transform, [12, 34, 1.5]);
    assert.strictEqual(viewportStyle(), 'translate(12px, 34px) scale(1.5)');
  });
});
