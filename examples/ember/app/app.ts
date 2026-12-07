import EmberApp from 'ember-strict-application-resolver';
import EmberRouter from '@ember/routing/router';
import 'ember-xyflow/style.css';

class Router extends EmberRouter {
  location = 'history';
  rootURL = '/';
}

Router.map(function () {
  this.route('generic-test', { path: '/tests/generic/*path' });
  this.route('examples', function () {
    this.route('backgrounds');
    this.route('color-mode');
    this.route('shadow-dom');
    this.route('reconnect');
    this.route('plugins');
    this.route('stress');
  });
});

export class App extends EmberApp {
  modules = {
    './router': Router,
    ...import.meta.glob('./routes/**/*', { eager: true }),
    ...import.meta.glob('./templates/**/*', { eager: true }),
  };
}
