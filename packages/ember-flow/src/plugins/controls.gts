import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import type { FitViewOptionsBase, PanelPosition } from '@xyflow/system';
import { consumeStore } from '../context.ts';
import type { Node } from '../types.ts';
import ControlButton from './control-button.gts';
import Panel from './panel.gts';

export interface ControlsSignature {
  Element: HTMLDivElement;
  Args: {
    showZoom?: boolean;
    showFitView?: boolean;
    showInteractive?: boolean;
    fitViewOptions?: FitViewOptionsBase<Node>;
    /** Default `bottom-left`. */
    position?: PanelPosition;
    ariaLabel?: string | null;
    /** Default `vertical`. */
    orientation?: 'horizontal' | 'vertical';
    onZoomIn?: () => void;
    onZoomOut?: () => void;
    onFitView?: () => void;
    onInteractiveChange?: (isInteractive: boolean) => void;
  };
  Blocks: {
    /** Rendered before the built-in buttons. */
    top: [];
    /** Rendered after the built-in buttons (add your own `<ControlButton>`s here). */
    default: [];
    zoomInIcon: [];
    zoomOutIcon: [];
    fitViewIcon: [];
    lockIcon: [];
    unlockIcon: [];
  };
}

/** Zoom, fit view and lock buttons (port of @xyflow/vue's Controls). */
export default class Controls extends Component<ControlsSignature> {
  store = consumeStore(this);

  get labels() {
    return this.store.ariaLabelConfig;
  }

  get label() {
    return this.args.ariaLabel ?? this.labels['controls.ariaLabel'];
  }

  get zoomInLabel() {
    return this.labels['controls.zoomIn.ariaLabel'];
  }

  get zoomOutLabel() {
    return this.labels['controls.zoomOut.ariaLabel'];
  }

  get fitViewLabel() {
    return this.labels['controls.fitView.ariaLabel'];
  }

  get interactiveLabel() {
    return this.labels['controls.interactive.ariaLabel'];
  }

  get isInteractive() {
    const { store } = this;
    return store.nodesDraggable || store.nodesConnectable || store.elementsSelectable;
  }

  get minZoomReached() {
    return this.store.transform[2] <= this.store.minZoom;
  }

  get maxZoomReached() {
    return this.store.transform[2] >= this.store.maxZoom;
  }

  get showZoom() {
    return this.args.showZoom ?? true;
  }

  get showFitView() {
    return this.args.showFitView ?? true;
  }

  get showInteractive() {
    return this.args.showInteractive ?? true;
  }

  zoomIn = () => {
    void this.store.zoomIn();
    this.args.onZoomIn?.();
  };

  zoomOut = () => {
    void this.store.zoomOut();
    this.args.onZoomOut?.();
  };

  fitView = () => {
    void this.store.fitView(this.args.fitViewOptions as never);
    this.args.onFitView?.();
  };

  toggleInteractive = () => {
    const next = !this.isInteractive;
    this.store.setInteractive(next);
    this.args.onInteractiveChange?.(next);
  };

  <template>
    <Panel
      class="ember-flow__controls {{if @orientation @orientation 'vertical'}}"
      @position={{if @position @position "bottom-left"}}
      @label={{this.label}}
      ...attributes
    >
      {{yield to="top"}}
      {{#if this.showZoom}}
        <ControlButton
          class="ember-flow__controls-zoomin"
          @disabled={{this.maxZoomReached}}
          @label={{this.zoomInLabel}}
          {{on "click" this.zoomIn}}
        >
          {{#if (has-block "zoomInIcon")}}{{yield to="zoomInIcon"}}{{else}}
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" aria-hidden="true"><path
                d="M32 18.133H18.133V32h-4.266V18.133H0v-4.266h13.867V0h4.266v13.867H32z"
              /></svg>
          {{/if}}
        </ControlButton>
        <ControlButton
          class="ember-flow__controls-zoomout"
          @disabled={{this.minZoomReached}}
          @label={{this.zoomOutLabel}}
          {{on "click" this.zoomOut}}
        >
          {{#if (has-block "zoomOutIcon")}}{{yield to="zoomOutIcon"}}{{else}}
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 5" aria-hidden="true"><path
                d="M0 0h32v4.2H0z"
              /></svg>
          {{/if}}
        </ControlButton>
      {{/if}}
      {{#if this.showFitView}}
        <ControlButton
          class="ember-flow__controls-fitview"
          @label={{this.fitViewLabel}}
          {{on "click" this.fitView}}
        >
          {{#if (has-block "fitViewIcon")}}{{yield to="fitViewIcon"}}{{else}}
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 30" aria-hidden="true"><path
                d="M3.692 4.63c0-.53.4-.938.939-.938h5.215V0H4.708C2.13 0 0 2.054 0 4.63v5.216h3.692V4.631zM27.354 0h-5.2v3.692h5.17c.53 0 .984.4.984.939v5.215H32V4.631A4.624 4.624 0 0027.354 0zm.954 24.83c0 .532-.4.94-.939.94h-5.215v3.768h5.215c2.577 0 4.631-2.13 4.631-4.707v-5.139h-3.692v5.139zm-23.677.94c-.531 0-.939-.4-.939-.94v-5.138H0v5.139c0 2.577 2.13 4.707 4.708 4.707h5.138V25.77H4.631z"
              /></svg>
          {{/if}}
        </ControlButton>
      {{/if}}
      {{#if this.showInteractive}}
        <ControlButton
          class="ember-flow__controls-interactive"
          @label={{this.interactiveLabel}}
          {{on "click" this.toggleInteractive}}
        >
          {{#if this.isInteractive}}
            {{#if (has-block "unlockIcon")}}{{yield to="unlockIcon"}}{{else}}
              <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 25 32" aria-hidden="true"><path
                  d="M21.333 10.667H19.81V7.619C19.81 3.429 16.38 0 12.19 0c-4.114 1.828-1.37 2.133.305 2.438 1.676.305 4.42 2.59 4.42 5.181v3.048H3.047A3.056 3.056 0 000 13.714v15.238A3.056 3.056 0 003.048 32h18.285a3.056 3.056 0 003.048-3.048V13.714a3.056 3.056 0 00-3.048-3.047zM12.19 24.533a3.056 3.056 0 01-3.047-3.047 3.056 3.056 0 013.047-3.048 3.056 3.056 0 013.048 3.048 3.056 3.056 0 01-3.048 3.047z"
                /></svg>
            {{/if}}
          {{else}}
            {{#if (has-block "lockIcon")}}{{yield to="lockIcon"}}{{else}}
              <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 25 32" aria-hidden="true"><path
                  d="M21.333 10.667H19.81V7.619C19.81 3.429 16.38 0 12.19 0 8 0 4.571 3.429 4.571 7.619v3.048H3.048A3.056 3.056 0 000 13.714v15.238A3.056 3.056 0 003.048 32h18.285a3.056 3.056 0 003.048-3.048V13.714a3.056 3.056 0 00-3.048-3.047zM12.19 24.533a3.056 3.056 0 01-3.047-3.047 3.056 3.056 0 013.047-3.048 3.056 3.056 0 013.048 3.048 3.056 3.056 0 01-3.048 3.047zm4.724-13.866H7.467V7.619c0-2.59 2.133-4.724 4.723-4.724 2.591 0 4.724 2.133 4.724 4.724v3.048z"
                /></svg>
            {{/if}}
          {{/if}}
        </ControlButton>
      {{/if}}
      {{yield}}
    </Panel>
  </template>
}
