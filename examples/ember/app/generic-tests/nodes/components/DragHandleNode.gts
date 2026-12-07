import type { TOC } from '@ember/component/template-only';
import type { NodeProps } from 'ember-xyflow';
import { htmlSafe } from '@ember/template';

const containerStyle = htmlSafe(
  'width: 100px; height: 50px; background: red; display: flex; align-items: center; justify-content: center;',
);
const handleStyle = htmlSafe('display: inline-block; width: 25px; height: 25px; background-color: green;');

/** Port of upstream DragHandleNode.vue. */
const DragHandleNode: TOC<{ Args: NodeProps }> = <template>
  <div class="container" style={{containerStyle}}>
    <div class="drag-handle custom-drag-handle" style={{handleStyle}}></div>
  </div>
</template>;

export default DragHandleNode;
