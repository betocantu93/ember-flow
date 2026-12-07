import { htmlSafe, type SafeString } from '@ember/template';
import type { Styles } from '../types.ts';

const UNITLESS = new Set(['zIndex', 'z-index', 'opacity', 'flex', 'flexGrow', 'flexShrink', 'order', 'fontWeight', 'lineHeight', 'strokeWidth', 'stroke-width', 'strokeOpacity', 'fillOpacity']);

function toKebab(key: string) {
  return key.startsWith('--') ? key : key.replace(/[A-Z]/g, (m) => `-${m.toLowerCase()}`);
}

/** `{ zIndex: 1, width: 10 }` -> `z-index: 1; width: 10px` as a SafeString for `style=`. */
export function styleString(...parts: (Styles | string | undefined | null)[]): SafeString {
  const out: string[] = [];
  for (const part of parts) {
    if (!part) continue;
    if (typeof part === 'string') {
      out.push(part);
      continue;
    }
    for (const [key, value] of Object.entries(part)) {
      if (value === undefined || value === null || value === '') continue;
      const css = typeof value === 'number' && !UNITLESS.has(key) ? `${value}px` : String(value);
      out.push(`${toKebab(key)}: ${css}`);
    }
  }
  return htmlSafe(out.join('; '));
}

export function classNames(...parts: (string | false | null | undefined | Record<string, unknown>)[]): string {
  const out: string[] = [];
  for (const part of parts) {
    if (!part) continue;
    if (typeof part === 'string') out.push(part);
    else for (const [key, on] of Object.entries(part)) if (on) out.push(key);
  }
  return out.join(' ');
}
