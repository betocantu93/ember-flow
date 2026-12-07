import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import { useEmberFlow, type NodeProps } from 'ember-xyflow';

// long enough for a test to interrupt the transition halfway
const duration = 5000;

const containerStyle = htmlSafe('display: flex; flex-direction: column; gap: 4px; padding: 8px; background: white;');

/** Port of upstream ViewportTransitionsNode.vue. */
export default class ViewportTransitionsNode extends Component<{ Args: NodeProps }> {
  flow = useEmberFlow(this);
  @tracked status = 'idle';

  track = async (name: string, transition: () => Promise<boolean>) => {
    this.status = `${name}: pending`;
    const ended = await transition();
    this.status = `${name}: ${ended ? 'ended' : 'interrupted'}`;
  };

  fitView = () => this.flow.fitView({ nodes: [{ id: 'target' }], duration });
  setCenter = () => this.flow.setCenter(800, 600, { zoom: 2, duration });
  zoomTo = () => this.flow.zoomTo(2, { duration });
  zoomIn = () => this.flow.zoomIn({ duration });
  setCenterBriefly = () => this.flow.setCenter(800, 600, { zoom: 2, duration: 200 });

  setCenterThenSetViewport = () => {
    const transition = this.flow.setCenter(800, 600, { zoom: 2, duration });
    void this.flow.setViewport({ x: 0, y: 0, zoom: 1 });
    return transition;
  };

  fitViewTwice = () => {
    const transition = this.flow.fitView({ nodes: [{ id: 'target' }], duration });
    setTimeout(() => this.flow.fitView({ nodes: [{ id: 'transitions' }], duration: 2000 }), 500);
    return transition;
  };

  <template>
    <div class="container" style={{containerStyle}}>
      <button class="nodrag" type="button" {{on "click" (fn this.track "fit view" this.fitView)}}>fit view</button>
      <button class="nodrag" type="button" {{on "click" (fn this.track "set center" this.setCenter)}}>set center</button>
      <button class="nodrag" type="button" {{on "click" (fn this.track "zoom to" this.zoomTo)}}>zoom to</button>
      <button class="nodrag" type="button" {{on "click" (fn this.track "zoom in" this.zoomIn)}}>zoom in</button>
      <button class="nodrag" type="button" {{on "click" (fn this.track "set center briefly" this.setCenterBriefly)}}>
        set center briefly
      </button>
      <button
        class="nodrag"
        type="button"
        {{on "click" (fn this.track "set center then set viewport" this.setCenterThenSetViewport)}}
      >
        set center then set viewport
      </button>
      <button class="nodrag" type="button" {{on "click" (fn this.track "fit view twice" this.fitViewTwice)}}>
        fit view twice
      </button>
      <div role="status">{{this.status}}</div>
    </div>
  </template>
}
