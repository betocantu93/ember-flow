// M0 spike S1 (R1) + S2 (R3). Kept as regression tests for the two platform assumptions.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { provide, getContext } from 'ember-provide-consume-context';
import { initialize } from 'ember-provide-consume-context/initializers/glimmer-overrides';

initialize();

class State {
  @tracked value = 'a';
}

class Provider extends Component<{ Args: { state: State }; Blocks: { default: [] } }> {
  @provide('spike:state')
  get state() {
    return this.args.state;
  }
  <template>{{yield}}</template>
}

class Consumer extends Component {
  state = getContext(this, 'spike:state') as State;
  <template><span class="consumer">{{this.state.value}}</span></template>
}

module('Spike | context library on ember-source 7.4 + strict resolver', function (hooks) {
  setupRenderingTest(hooks);

  test('getContext in a field initializer sees the provider and stays reactive', async function (assert) {
    const state = new State();
    await render(<template><Provider @state={{state}}><div><Consumer /></div></Provider></template>);
    assert.dom('.consumer').hasText('a');
    state.value = 'b';
    await settled();
    assert.dom('.consumer').hasText('b');
  });

  test('context crosses an in-element portal', async function (assert) {
    const state = new State();
    const target = document.createElement('div');
    target.id = 'portal-target';
    document.querySelector('#ember-testing')!.append(target);
    await render(
      <template>
        <Provider @state={{state}}>{{#in-element target insertBefore=null}}<Consumer />{{/in-element}}</Provider>
      </template>,
    );
    assert.dom('#portal-target .consumer').hasText('a');
  });

  test('two providers are isolated', async function (assert) {
    const a = new State();
    const b = new State();
    b.value = 'z';
    await render(
      <template>
        <Provider @state={{a}}><Consumer /></Provider>
        <Provider @state={{b}}><Consumer /></Provider>
      </template>,
    );
    assert.deepEqual([...document.querySelectorAll('.consumer')].map((e) => e.textContent), ['a', 'z']);
  });
});

module('Spike | in-element from inside <svg> into an HTML element', function (hooks) {
  setupRenderingTest(hooks);

  test('children are created in the HTML namespace', async function (assert) {
    const target = document.createElement('div');
    document.querySelector('#ember-testing')!.append(target);
    await render(
      <template>
        <svg><g>{{#in-element target insertBefore=null}}<div class="label">label</div>{{/in-element}}</g></svg>
      </template>,
    );
    const label = target.querySelector('.label')!;
    assert.strictEqual(label.namespaceURI, 'http://www.w3.org/1999/xhtml');
  });
});
