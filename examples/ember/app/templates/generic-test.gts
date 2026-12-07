import type { TOC } from '@ember/component/template-only';
import { array } from '@ember/helper';
import { configFor } from '#app/generic-tests/index.ts';
import Flow from '#app/generic-tests/flow.gts';

const GenericTest: TOC<{ Args: { model: string } }> = <template>
  {{#let (configFor @model) as |config|}}
    {{#if config}}
      {{! keyed by path so navigating between tests builds a fresh flow, like upstream's :key="route.path" }}
      {{#each (array @model) key="@identity"}}
        <Flow @config={{config}} />
      {{/each}}
    {{else}}
      <div>404: This route doesn't exist.</div>
    {{/if}}
  {{/let}}
</template>;

export default GenericTest;
