import Route from '@ember/routing/route';

export default class GenericTestRoute extends Route {
  model(params: { path: string }) {
    return params.path;
  }
}
