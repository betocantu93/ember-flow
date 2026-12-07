import type { TOC } from '@ember/component/template-only';
import EdgeWrapper from './edge-wrapper.gts';
import MarkerDefinitions from './marker-definitions.gts';
import type { FlowStore } from '../store/flow-store.ts';

const EdgeRenderer: TOC<{ Args: { store: FlowStore } }> = <template>
  <div class="ember-flow__edges">
    <MarkerDefinitions @store={{@store}} />
    {{#each @store.visibleEdgeIds key="@identity" as |id|}}
      <EdgeWrapper @id={{id}} @store={{@store}} />
    {{/each}}
  </div>
</template>;

export default EdgeRenderer;
