import type { TOC } from '@ember/component/template-only';
import type { SelectionRect } from '@xyflow/system';
import { styleString } from '../utils/style.ts';

const rectStyle = (rect: SelectionRect) =>
  styleString({
    width: `${rect.width}px`,
    height: `${rect.height}px`,
    transform: `translate(${rect.x}px, ${rect.y}px)`,
  });

/** The marquee drawn while dragging out a selection. */
const UserSelection: TOC<{ Args: { rect: SelectionRect } }> = <template>
  <div class="ember-flow__selection ember-flow__container" style={{rectStyle @rect}}></div>
</template>;

export default UserSelection;
