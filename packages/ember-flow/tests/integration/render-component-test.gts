import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { settled, waitUntil } from '@ember/test-helpers';
import { renderComponent } from '@ember/renderer';
import { EmberFlow, EmberFlowProvider, MiniMap, type Node } from '#src/index.ts';
import 'ember-xyflow/style.css';

const nodes: Node[] = [
  { id: 'a', position: { x: 0, y: 0 }, data: { label: 'A' } },
  { id: 'b', position: { x: 0, y: 100 }, data: { label: 'B' } },
];

const Flow = <template>
  <div style="width: 600px; height: 400px">
    <EmberFlow @nodes={{nodes}}><MiniMap /></EmberFlow>
  </div>
</template>;

const ProvidedFlow = <template>
  <EmberFlowProvider>
    <div style="width: 600px; height: 400px"><EmberFlow @nodes={{nodes}} /></div>
  </EmberFlowProvider>
</template>;

// renderComponent's owner defaults to a plain `{}` with no `lookup`. The docs site mounts its demos
// this way, and the context library used to throw there when no outer provider existed.
module('Integration | renderComponent root', function (hooks) {
  setupRenderingTest(hooks);

  for (const [name, component] of [
    ['a flow', Flow],
    ['a flow inside EmberFlowProvider', ProvidedFlow],
  ] as const) {
    test(`${name} renders with a plain-object owner`, async function (assert) {
      const into = document.createElement('div');
      document.querySelector('#ember-testing')!.append(into);
      const result = renderComponent(component, { into, owner: {} });
      try {
        await waitUntil(() => into.querySelectorAll('.ember-flow__node').length === 2);
        await settled();
        assert.strictEqual(into.querySelectorAll('.ember-flow__node').length, 2);
        if (component === Flow) assert.ok(into.querySelector('.ember-flow__minimap'), 'plugins find the store');
      } finally {
        result.destroy();
        into.remove();
      }
    });
  }
});
