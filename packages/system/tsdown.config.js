import { defineConfig } from 'tsdown';

// Same build as upstream's packages/system/tsdown.config.js (minus publint/attw: never published).
export default defineConfig({
  entry: 'src/index.ts',
  format: 'esm',
  platform: 'neutral',
  target: 'es2020',
  clean: true,
  minify: false,
  sourcemap: true,
  dts: true,
});
