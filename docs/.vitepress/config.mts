import { defineConfig } from 'vitepress';
import type { Plugin } from 'vite';
import { ember, extensions } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';

// GitHub Pages serves the site from /ember-flow/; local dev and preview use /.
const base = process.env.DOCS_BASE ?? '/';
/** Absolute URL of the deployed site, for social cards (og:image must be absolute). */
const siteUrl = 'https://betocantu93.github.io/ember-flow/';

/**
 * Vue owns `.md`/`.vue`; Ember compiles `.gjs`/`.gts` (the demos) and the addon's dist through
 * `@embroider/vite` and the Babel chain in `docs/babel.config.cjs` (same setup as examples/ember).
 * Babel skips VitePress, Vue and Markdown modules: they need none of the Ember transforms.
 *
 * Do not add `@glimmer/tracking` to docs/package.json: with it declared, the demos' imports resolve
 * to the npm package (1.x, with its own copy of `@glimmer/validator`) instead of ember-source's, and
 * `@tracked` fields in demos stop re-rendering. Undeclared, Embroider resolves it to ember-source.
 */
const notEmber = [
  /\.vue($|\?)/,
  /\.md($|\?)/,
  /[\\/]node_modules[\\/](\.pnpm[\\/][^\\/]+[\\/]node_modules[\\/])?(vitepress|vue|@vue|@vueuse|shiki|@shikijs|@docsearch|minisearch|mark\.js|focus-trap|tabbable)[\\/]/,
];

/**
 * In `build`, Embroider's resolver always emits `@embroider/virtual/vendor.{js,css}` (classic-addon
 * vendor files, empty here). VitePress links the first CSS asset of the client bundle as the site
 * stylesheet, so the empty vendor.css would replace the theme's CSS. Nothing imports these files.
 */
function dropEmbroiderVirtualAssets(): Plugin {
  return {
    name: 'docs:drop-embroider-virtual-assets',
    enforce: 'post',
    generateBundle(_options, bundle) {
      for (const [fileName, output] of Object.entries(bundle)) {
        if (output.type === 'asset' && /(^|\/)embroider-virtual-/.test(fileName)) {
          delete bundle[fileName];
        }
      }
    },
  };
}

export default defineConfig({
  title: 'Ember Flow',
  description: 'Node-based editors, workflows and diagrams for Ember. A port of xyflow (React Flow).',
  base,
  cleanUrls: true,
  lastUpdated: false,
  head: [
    ['link', { rel: 'icon', href: `${base}favicon.svg`, type: 'image/svg+xml' }],
    ['meta', { name: 'theme-color', content: '#e04e39' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: 'Ember Flow' }],
    ['meta', { property: 'og:title', content: 'Ember Flow: node-based UIs for Ember (ember-xyflow)' }],
    ['meta', { property: 'og:description', content: 'A port of xyflow (React Flow) to Ember, built on @xyflow/system. pnpm add ember-xyflow' }],
    ['meta', { property: 'og:image', content: `${siteUrl}og.png` }],
    ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
  ],

  themeConfig: {
    logo: '/favicon.svg',
    nav: [
      { text: 'Guide', link: '/guide/getting-started' },
      { text: 'Examples', link: '/examples/' },
      { text: 'API', link: '/api/ember-flow' },
      { text: 'xyflow', link: 'https://xyflow.com' },
    ],
    socialLinks: [{ icon: 'github', link: 'https://github.com/betocantu93/ember-flow' }],
    sidebar: {
      '/examples/': [
        {
          text: 'Examples',
          items: [
            { text: 'Overview', link: '/examples/' },
            { text: 'Workflow editor', link: '/examples/workflow-editor' },
            { text: 'Computing flow', link: '/examples/computing' },
            { text: 'Mind map', link: '/examples/mind-map' },
            { text: '1,000 nodes', link: '/examples/stress' },
          ],
        },
      ],
      '/': [
      {
        text: 'Guide',
        items: [
          { text: 'Getting started', link: '/guide/getting-started' },
          { text: 'Concepts', link: '/guide/concepts' },
          { text: 'Custom nodes', link: '/guide/custom-nodes' },
          { text: 'Interaction', link: '/guide/interaction' },
          { text: 'Edges', link: '/guide/edges' },
          { text: 'Connections', link: '/guide/connections' },
          { text: 'Hooks', link: '/guide/hooks' },
          { text: 'Plugins', link: '/guide/plugins' },
          { text: 'Testing', link: '/guide/testing' },
        ],
      },
      {
        text: 'API reference',
        items: [
          { text: '&lt;EmberFlow&gt;', link: '/api/ember-flow' },
          { text: 'FlowStore', link: '/api/store' },
          { text: 'Types', link: '/api/types' },
        ],
      },
      ],
    },
    search: { provider: 'local' },
    outline: { level: [2, 3] },
    footer: {
      message: 'MIT licensed. Built on @xyflow/system.',
    },
  },

  vite: {
    plugins: [
      ember(),
      babel({
        babelHelpers: 'inline',
        extensions,
        exclude: notEmber,
      }),
      dropEmbroiderVirtualAssets(),
    ],
    // ember() turns Vite's esbuild TypeScript transform off (Babel compiles Ember's TS so decorators
    // work). Turn it back on for the Vue side only: `<script lang="ts">` blocks and the theme's .ts.
    esbuild: {
      include: [/\.vue\?vue&.*lang\.ts$/, /[\\/]\.vitepress[\\/].*\.m?ts$/],
    },
    resolve: {
      // ember() replaces Vite's default extension list; keep Vue's.
      extensions: [...extensions, '.vue'],
    },
    build: {
      // ember() asks for terser in production builds; esbuild is what VitePress uses and needs no extra dep.
      minify: 'esbuild',
    },
    server: {
      port: 5173,
      // Rebuilds of the addon's dist/ (rollup --watch) should reach the dev server.
      watch: { ignored: ['!**/node_modules/ember-flow/**'] },
    },
  },
});
