import { defineConfig } from 'vite';
import { extensions, ember } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';

export default defineConfig({
  plugins: [ember(), babel({ babelHelpers: 'inline', extensions })],
  server: {
    // Rebuilds of the addon's dist/ (rollup --watch) should reach the dev server.
    watch: { ignored: ['!**/node_modules/ember-flow/**'] },
  },
});
