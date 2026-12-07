import type { TOC } from '@ember/component/template-only';

export interface ControlButtonSignature {
  Element: HTMLButtonElement;
  Args: { disabled?: boolean; label?: string };
  Blocks: { default: [] };
}

/** A button styled like the built-in Controls buttons. Add your own with `{{on "click" ...}}`. */
const ControlButton: TOC<ControlButtonSignature> = <template>
  <button
    type="button"
    class="ember-flow__controls-button"
    disabled={{@disabled}}
    aria-label={{@label}}
    title={{@label}}
    ...attributes
  >
    {{yield}}
  </button>
</template>;

export default ControlButton;
