import type { FlowConfig } from './types.ts';

const configs = import.meta.glob<FlowConfig>(['./**/*.ts', '!./index.ts', '!./types.ts'], { eager: true, import: 'default' });

/** `pane/general` -> the default export of `./pane/general.ts`, like upstream's GenericTests.vue. */
export function configFor(path: string): FlowConfig | undefined {
  return configs[`./${path.replace(/\/$/, '')}.ts`];
}
