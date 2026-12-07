// Placeholder: ported from upstream in M2 (custom nodes).
import type { TOC } from '@ember/component/template-only';
import type { NodeProps } from 'ember-flow';

const PlaceholderNode: TOC<{ Args: NodeProps }> = <template>{{@data.label}}</template>;

export default PlaceholderNode;
