import type { TOC } from '@ember/component/template-only';
import { Position } from '@xyflow/system';
import Handle from '../components/handle.gts';
import { labelOf } from './label.ts';
import type { NodeProps } from '../types.ts';

const InputNode: TOC<{ Args: NodeProps }> = <template>
  {{labelOf @data}}
  <Handle @type="source" @position={{if @sourcePosition @sourcePosition Position.Bottom}} @isConnectable={{@isConnectable}} />
</template>;

export default InputNode;
