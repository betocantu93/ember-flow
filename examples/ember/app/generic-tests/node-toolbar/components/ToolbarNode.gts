// Placeholder: ported from upstream in M2 (custom nodes).
import type { TOC } from '@ember/component/template-only';
import type { Node, NodeProps } from 'ember-flow';

type LabelNode = Node<{ label?: string }>;

const PlaceholderNode: TOC<{ Args: NodeProps<LabelNode> }> = <template>{{@data.label}}</template>;

export default PlaceholderNode;
