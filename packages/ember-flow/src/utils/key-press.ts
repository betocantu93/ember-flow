import { tracked } from '@glimmer/tracking';
import { isInputDOMNode } from '@xyflow/system';
import type { KeyCode } from '../types.ts';

// Port of @xyflow/vue's useKeyPress (same matching rules as React Flow's useKeyPress).

type KeyOrCode = 'key' | 'code';

function wasModifierPressed(event: KeyboardEvent) {
  return event.ctrlKey || event.metaKey || event.shiftKey || event.altKey;
}

function isKeyMatch(pressedKey: string, keyToMatch: string, pressedKeys: Set<string>, isKeyUp: boolean) {
  const keyCombination = keyToMatch
    .replace('+', '\n')
    .replace('\n\n', '\n+')
    .split('\n')
    .map((k) => k.trim().toLowerCase());

  if (keyCombination.length === 1) {
    return pressedKey.toLowerCase() === keyToMatch.toLowerCase();
  }

  // remove the key *after* checking for a match, otherwise 'shift+a' would never be unmatched
  if (!isKeyUp) {
    pressedKeys.add(pressedKey.toLowerCase());
  }

  const isMatch =
    (isKeyUp || keyCombination.length === pressedKeys.size) && keyCombination.every((key) => pressedKeys.has(key));

  if (isKeyUp) {
    pressedKeys.delete(pressedKey.toLowerCase());
  }

  return isMatch;
}

function useKeyOrCode(code: string, keysToWatch: string | string[]): KeyOrCode {
  return keysToWatch.includes(code) ? 'code' : 'key';
}

export interface KeyPressOptions {
  actInsideInputWithModifier?: boolean;
  preventDefault?: boolean;
}

/**
 * Tracks whether a key (or combination) is pressed. `pressed` is tracked, so templates and getters
 * that read it re-render. Listens on `document` (or the given target) until `destroy()`.
 */
export class KeyPressTracker {
  @tracked pressed = false;
  /** Untracked shadow of `pressed`, so the tracker never reads its own tracked state before writing it. */
  #pressed = false;

  #keyFilter: KeyCode = null;
  #pressedKeys = new Set<string>();
  #modifierPressed = false;
  #target: EventTarget;
  #options: KeyPressOptions;

  constructor(keyFilter: KeyCode, options: KeyPressOptions = {}, target: EventTarget = document) {
    this.#target = target;
    this.#options = options;
    this.update(keyFilter);

    target.addEventListener('keydown', this.#onKeyDown as EventListener);
    target.addEventListener('keyup', this.#onKeyUp as EventListener);
    window.addEventListener('blur', this.#reset);
    window.addEventListener('contextmenu', this.#reset);
  }

  update(keyFilter: KeyCode) {
    const previous = this.#keyFilter;
    if (previous === keyFilter) {
      return;
    }
    this.#keyFilter = keyFilter;

    if (keyFilter === null || typeof keyFilter === 'boolean' || typeof previous === 'boolean') {
      this.#reset();
    }
  }

  destroy() {
    this.#target.removeEventListener('keydown', this.#onKeyDown as EventListener);
    this.#target.removeEventListener('keyup', this.#onKeyUp as EventListener);
    window.removeEventListener('blur', this.#reset);
    window.removeEventListener('contextmenu', this.#reset);
  }

  #matches(event: KeyboardEvent): boolean {
    const keyFilter = this.#keyFilter;
    if (keyFilter === null || typeof keyFilter === 'boolean') {
      return false;
    }
    if (!event.code && !event.key) {
      return false;
    }
    const keyOrCode = useKeyOrCode(event.code, keyFilter);
    const isKeyUp = event.type === 'keyup';
    if (Array.isArray(keyFilter)) {
      return keyFilter.some((key) => isKeyMatch(event[keyOrCode], key, this.#pressedKeys, isKeyUp));
    }
    return isKeyMatch(event[keyOrCode], keyFilter, this.#pressedKeys, isKeyUp);
  }

  #onKeyDown = (event: KeyboardEvent) => {
    if (!this.#matches(event)) {
      return;
    }
    const actInsideInputWithModifier = this.#options.actInsideInputWithModifier ?? true;
    const preventDefault = this.#options.preventDefault ?? true;

    this.#modifierPressed = wasModifierPressed(event);

    const preventAction =
      (!this.#modifierPressed || (this.#modifierPressed && !actInsideInputWithModifier)) && isInputDOMNode(event);
    if (preventAction) {
      return;
    }

    const target = (event.composedPath?.()?.[0] || event.target) as Element | null;
    const isInteractiveElement = target?.nodeName === 'BUTTON' || target?.nodeName === 'A';

    if (preventDefault && (this.#modifierPressed || !isInteractiveElement)) {
      event.preventDefault();
    }

    this.#setPressed(true);
  };

  #onKeyUp = (event: KeyboardEvent) => {
    // macOS suppresses keyup for other keys while Meta is held
    if (event.key === 'Meta') {
      this.#pressedKeys.clear();
    }
    if (!this.#matches(event)) {
      return;
    }
    const actInsideInputWithModifier = this.#options.actInsideInputWithModifier ?? true;

    if (this.#pressed) {
      const preventAction =
        (!this.#modifierPressed || (this.#modifierPressed && !actInsideInputWithModifier)) && isInputDOMNode(event);
      if (preventAction) {
        return;
      }
      this.#modifierPressed = false;
      this.#setPressed(false);
    }
  };

  #reset = () => {
    this.#modifierPressed = false;
    this.#pressedKeys.clear();
    this.#setPressed(this.#keyFilter === true);
  };

  #listeners = new Set<(pressed: boolean) => void>();

  /** Called with the new value whenever `pressed` flips (outside of rendering: from key events). */
  onChange(listener: (pressed: boolean) => void): () => void {
    this.#listeners.add(listener);
    return () => this.#listeners.delete(listener);
  }

  #setPressed(value: boolean) {
    if (this.#pressed !== value) {
      this.#pressed = value;
      this.pressed = value;
      for (const listener of this.#listeners) listener(value);
    }
  }
}
