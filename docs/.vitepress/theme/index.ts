import { h } from 'vue';
import DefaultTheme from 'vitepress/theme';
import type { Theme } from 'vitepress';
import EmberDemo from './EmberDemo.vue';
import HeroDemo from './HeroDemo.vue';
import './custom.css';

export default {
  extends: DefaultTheme,
  // The home page hero shows a live flow where VitePress would put an image.
  Layout: () => h(DefaultTheme.Layout, null, { 'home-hero-image': () => h(HeroDemo) }),
  enhanceApp({ app }) {
    app.component('EmberDemo', EmberDemo);
  },
} satisfies Theme;
