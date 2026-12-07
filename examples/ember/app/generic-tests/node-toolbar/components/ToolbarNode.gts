import type { TOC } from '@ember/component/template-only';
import { Handle, NodeToolbar, Position, type Node, type NodeProps } from 'ember-xyflow';

type ToolbarData = {
  label: string;
  toolbarPosition?: Position;
  toolbarAlign?: 'start' | 'center' | 'end';
  toolbarVisible?: boolean;
};

/** Port of upstream generic-tests/node-toolbar/components/ToolbarNode.vue. */
const ToolbarNode: TOC<{ Args: NodeProps<Node<ToolbarData>> }> = <template>
  {{! data-id lets the e2e suite find the toolbar element and compare it against its node }}
  <NodeToolbar
    data-id={{@id}}
    @isVisible={{@data.toolbarVisible}}
    @position={{@data.toolbarPosition}}
    @align={{@data.toolbarAlign}}
  >
    <button type="button">delete</button>
    <button type="button">copy</button>
    <button type="button">expand</button>
  </NodeToolbar>
  <div>{{@data.label}}</div>
  <Handle @type="target" @position={{Position.Left}} />
  <Handle @type="source" @position={{Position.Right}} />
</template>;

export default ToolbarNode;
