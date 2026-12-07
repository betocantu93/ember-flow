import type { TOC } from '@ember/component/template-only';
import { XY_RESIZER_HANDLE_POSITIONS, XY_RESIZER_LINE_POSITIONS } from '@xyflow/system';
import NodeResizeControl, { type NodeResizeControlArgs } from './node-resize-control.gts';
import type { Styles } from '../types.ts';

export interface NodeResizerSignature {
  Args: Omit<NodeResizeControlArgs, 'variant' | 'position'> & {
    /** Default true. */
    isVisible?: boolean;
    handleClassName?: string;
    handleStyle?: Styles;
    lineClassName?: string;
    lineStyle?: Styles;
  };
}

const show = (visible: boolean | undefined) => visible ?? true;

/** Resize lines on all four sides and handles on all four corners of a node. */
const NodeResizer: TOC<NodeResizerSignature> = <template>
  {{#if (show @isVisible)}}
    {{#each XY_RESIZER_LINE_POSITIONS as |position|}}
      <NodeResizeControl
        class={{@lineClassName}}
        @style={{@lineStyle}}
        @nodeId={{@nodeId}}
        @position={{position}}
        @variant="line"
        @color={{@color}}
        @minWidth={{@minWidth}}
        @minHeight={{@minHeight}}
        @maxWidth={{@maxWidth}}
        @maxHeight={{@maxHeight}}
        @shouldResize={{@shouldResize}}
        @keepAspectRatio={{@keepAspectRatio}}
        @autoScale={{@autoScale}}
        @onResizeStart={{@onResizeStart}}
        @onResize={{@onResize}}
        @onResizeEnd={{@onResizeEnd}}
      />
    {{/each}}
    {{#each XY_RESIZER_HANDLE_POSITIONS as |position|}}
      <NodeResizeControl
        class={{@handleClassName}}
        @style={{@handleStyle}}
        @nodeId={{@nodeId}}
        @position={{position}}
        @color={{@color}}
        @minWidth={{@minWidth}}
        @minHeight={{@minHeight}}
        @maxWidth={{@maxWidth}}
        @maxHeight={{@maxHeight}}
        @shouldResize={{@shouldResize}}
        @keepAspectRatio={{@keepAspectRatio}}
        @autoScale={{@autoScale}}
        @onResizeStart={{@onResizeStart}}
        @onResize={{@onResize}}
        @onResizeEnd={{@onResizeEnd}}
      />
    {{/each}}
  {{/if}}
</template>;

export default NodeResizer;
