import Component from '@glimmer/component';
import { cached } from '@glimmer/tracking';
import { errorMessages, getMarkerId, MarkerType, type EdgeMarkerType, type MarkerProps } from '@xyflow/system';
import type { FlowStore } from '../store/flow-store.ts';
import { styleString } from '../utils/style.ts';

/** One `<marker>` per distinct edge marker (port of @xyflow/vue's MarkerDefinitions/MarkerSymbols). */
export default class MarkerDefinitions extends Component<{ Args: { store: FlowStore } }> {
  @cached
  get markers(): Required<Pick<MarkerProps, 'id'>>[] & MarkerProps[] {
    const { store } = this.args;
    const ids = new Set<string>();
    const markers: MarkerProps[] = [];
    const defaultColor = store.defaultMarkerColor;
    const create = (marker?: EdgeMarkerType) => {
      if (!marker) return;
      const type = typeof marker === 'object' ? marker.type : marker;
      if (type !== MarkerType.Arrow && type !== MarkerType.ArrowClosed) {
        store.reportError('009', errorMessages['error009'](String(type)));
        return;
      }
      const id = getMarkerId(marker, store.id);
      if (ids.has(id)) return;
      ids.add(id);
      markers.push(
        typeof marker === 'object'
          ? { ...marker, id, color: marker.color || defaultColor }
          : { id, color: defaultColor, type: marker as MarkerType },
      );
    };
    create(store.connectionLineOptions?.markerEnd);
    create(store.connectionLineOptions?.markerStart);
    const defaults = store.defaultEdgeOptions;
    for (const edge of store.edges) {
      create(edge.markerStart ?? defaults?.markerStart);
      create(edge.markerEnd ?? defaults?.markerEnd);
    }
    return markers.sort((a, b) => a.id.localeCompare(b.id));
  }

  isClosed = (m: MarkerProps) => m.type === MarkerType.ArrowClosed;
  isArrow = (m: MarkerProps) => m.type === MarkerType.Arrow;
  size = (n: number | undefined) => `${n ?? 12.5}`;
  closedStyle = (m: MarkerProps) =>
    styleString(m.color ? { stroke: m.color, fill: m.color, strokeWidth: m.strokeWidth ?? 1 } : { strokeWidth: m.strokeWidth ?? 1 });
  arrowStyle = (m: MarkerProps) =>
    styleString(m.color ? { stroke: m.color, strokeWidth: m.strokeWidth ?? 1 } : { strokeWidth: m.strokeWidth ?? 1 });

  <template>
    <svg class="ember-flow__marker ember-flow__container" aria-hidden="true">
      <defs>
        {{#each this.markers key="id" as |m|}}
          <marker
            id={{m.id}}
            class="ember-flow__arrowhead"
            viewBox="-10 -10 20 20"
            refX="0"
            refY="0"
            markerWidth={{this.size m.width}}
            markerHeight={{this.size m.height}}
            markerUnits={{if m.markerUnits m.markerUnits "strokeWidth"}}
            orient={{if m.orient m.orient "auto-start-reverse"}}
          >
            {{#if (this.isClosed m)}}
              <polyline
                class="arrowclosed"
                style={{this.closedStyle m}}
                stroke-linecap="round"
                stroke-linejoin="round"
                points="-5,-4 0,0 -5,4 -5,-4"
              />
            {{else if (this.isArrow m)}}
              <polyline
                class="arrow"
                style={{this.arrowStyle m}}
                stroke-linecap="round"
                stroke-linejoin="round"
                fill="none"
                points="-5,-4 0,0 -5,4"
              />
            {{/if}}
          </marker>
        {{/each}}
      </defs>
    </svg>
  </template>
}
