// Ember versions Ember Flow is tested against (DESIGN.md M8). The floor, 6.8, is the first LTS
// with `@ember/reactive/collections` (trackedMap), which the store relies on.
const scenario = (name, version) => ({
  name,
  npm: { devDependencies: { 'ember-source': `npm:ember-source@${version}` } },
});

export default {
  scenarios: [
    scenario('ember-lts-6.8', '~6.8.0'),
    scenario('ember-lts-6.12', '~6.12.0'),
    scenario('ember-latest', 'latest'),
    scenario('ember-beta', 'beta'),
    scenario('ember-alpha', 'alpha'),
  ],
};
