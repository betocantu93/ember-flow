import Component from '@glimmer/component';
import { Background, EmberFlow, type Node } from 'ember-xyflow';
import type { BackgroundSignature } from 'ember-xyflow';

type BgProps = BackgroundSignature['Args'];

class Flow extends Component<{ Args: { id: string; bgProps: BgProps[] } }> {
  nodes: Node[] = [{ id: '1', data: { label: 'Node 1' }, position: { x: 50, y: 50 } }];

  <template>
    <EmberFlow @id={{@id}} @nodes={{this.nodes}}>
      {{#each @bgProps as |bg index|}}
        <Background
          @id="{{index}}"
          @variant={{bg.variant}}
          @gap={{bg.gap}}
          @offset={{bg.offset}}
          @color={{bg.color}}
        />
      {{/each}}
    </EmberFlow>
  </template>
}

const a: BgProps[] = [{ variant: 'dots' }];
const b: BgProps[] = [{ variant: 'lines', gap: [50, 50] }];
const c: BgProps[] = [{ variant: 'cross', gap: [100, 50] }];
const d: BgProps[] = [
  { variant: 'lines', gap: 10 },
  { variant: 'lines', gap: 100, offset: 2, color: '#ccc' },
];

/** Port of upstream examples/vue Backgrounds/BackgroundsExample.vue. */
<template>
  <div class="ember-flow__example-backgrounds">
    <Flow @id="flow-a" @bgProps={{a}} />
    <Flow @id="flow-b" @bgProps={{b}} />
    <Flow @id="flow-c" @bgProps={{c}} />
    <Flow @id="flow-d" @bgProps={{d}} />
  </div>
</template>
