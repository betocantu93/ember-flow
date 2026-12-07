import type { TOC } from '@ember/component/template-only';
import EdgeRenderer from './edge-renderer.gts';
import ConnectionLine from '../components/connection-line.gts';
import NodeRenderer from './node-renderer.gts';
import Pane from './pane.gts';
import Viewport from './viewport.gts';
import PanZoom from '../modifiers/pan-zoom.ts';
import ResizeObserverModifier from '../modifiers/resize-observer.ts';
import FitViewOnInit from '../modifiers/fit-view-on-init.ts';
import InitEvents from '../modifiers/init-events.ts';
import type { FlowStore } from '../store/flow-store.ts';

const ZoomPane: TOC<{ Args: { store: FlowStore } }> = <template>
  <div
    class="ember-flow__renderer ember-flow__container"
    {{PanZoom @store}}
    {{ResizeObserverModifier @store}}
    {{FitViewOnInit @store}}
    {{InitEvents @store}}
  >
    <Pane @store={{@store}}>
      <Viewport @store={{@store}}>
        <EdgeRenderer @store={{@store}} />
        <ConnectionLine @store={{@store}} />
        <div class="ember-flow__edgelabel-renderer"></div>
        <NodeRenderer @store={{@store}} />
        <div class="ember-flow__viewport-portal"></div>
      </Viewport>
    </Pane>
  </div>
</template>;

export default ZoomPane;
