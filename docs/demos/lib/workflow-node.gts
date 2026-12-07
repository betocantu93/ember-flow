import Component from '@glimmer/component';
import type { TOC } from '@ember/component/template-only';
import { Handle, Position, type Node, type NodeProps } from 'ember-xyflow';

// Icons: 24x24, stroke-based, drawn with currentColor.
type Icon = TOC<{ Element: SVGSVGElement }>;
const Zap: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><path d="M13 2 3 14h9l-1 8 10-12h-9l1-8z" /></svg>
</template>;
const Shield: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" /><path d="m9 12 2 2 4-4" /></svg>
</template>;
const Sparkles: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><path d="M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9z" /><path d="M19 15l.9 2.1L22 18l-2.1.9L19 21l-.9-2.1L16 18l2.1-.9z" /></svg>
</template>;
const Branch: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><circle cx="6" cy="6" r="2.5" /><circle cx="6" cy="18" r="2.5" /><circle cx="18" cy="8" r="2.5" /><path d="M6 8.5v7" /><path d="M18 10.5c0 4-6 3-11 6" /></svg>
</template>;
const Mail: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><rect x="2.5" y="4.5" width="19" height="15" rx="2" /><path d="m3 7 9 6 9-6" /></svg>
</template>;
const Database: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><ellipse cx="12" cy="5.5" rx="8" ry="3" /><path d="M4 5.5v13c0 1.7 3.6 3 8 3s8-1.3 8-3v-13" /><path d="M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3" /></svg>
</template>;
const Clock: Icon = <template>
  <svg viewBox="0 0 24 24" ...attributes><circle cx="12" cy="12" r="9" /><path d="M12 7v5l3 2" /></svg>
</template>;

export const ICONS = { zap: Zap, shield: Shield, sparkles: Sparkles, branch: Branch, mail: Mail, database: Database, clock: Clock };

/** trigger: starts a run (no input). action: does something. logic: routes. data: reads or writes. */
export type StepKind = 'trigger' | 'action' | 'logic' | 'data';
export type StepStatus = 'idle' | 'running' | 'done';
export type StepData = {
  title: string;
  subtitle: string;
  kind: StepKind;
  icon: keyof typeof ICONS;
  status?: StepStatus;
};
export type StepNode = Node<StepData, 'step'>;

/** The palette the editor offers, and the defaults a new step gets. */
export const STEP_TEMPLATES: StepData[] = [
  { title: 'Webhook', subtitle: 'When a request arrives', kind: 'trigger', icon: 'zap' },
  { title: 'Schedule', subtitle: 'Every day at 9:00', kind: 'trigger', icon: 'clock' },
  { title: 'Validate', subtitle: 'Check required fields', kind: 'logic', icon: 'shield' },
  { title: 'If / else', subtitle: 'Route on a condition', kind: 'logic', icon: 'branch' },
  { title: 'Enrich', subtitle: 'Look up company data', kind: 'action', icon: 'sparkles' },
  { title: 'Send email', subtitle: 'From a template', kind: 'action', icon: 'mail' },
  { title: 'Save record', subtitle: 'Upsert into a table', kind: 'data', icon: 'database' },
];

/** A card with an icon, a title, a subtitle and a run status. Triggers have no input handle. */
export class StepNodeView extends Component<{ Args: NodeProps<StepNode> }> {
  get Icon() {
    return ICONS[this.args.data.icon] ?? Zap;
  }

  get isTrigger() {
    return this.args.data.kind === 'trigger';
  }

  get statusLabel() {
    return this.args.data.status === 'running' ? 'Running' : this.args.data.status === 'done' ? 'Done' : null;
  }

  <template>
    {{#unless this.isTrigger}}
      <Handle @type="target" @position={{Position.Left}} />
    {{/unless}}
    <div class="wf-step wf-step--{{@data.kind}} wf-step--{{if @data.status @data.status 'idle'}}">
      <span class="wf-step__icon"><this.Icon class="wf-icon" /></span>
      <span class="wf-step__text">
        <span class="wf-step__title">{{@data.title}}</span>
        <span class="wf-step__subtitle">{{@data.subtitle}}</span>
      </span>
      {{#if this.statusLabel}}
        <span class="wf-step__status">{{this.statusLabel}}</span>
      {{/if}}
    </div>
    <Handle @type="source" @position={{Position.Right}} />
  </template>
}

export const stepNodeTypes = { step: StepNodeView };
