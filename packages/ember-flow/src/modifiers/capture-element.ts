import { modifier } from 'ember-modifier';

/** Hands an element to a callback on insert (and `null` on teardown). */
export default modifier<{ Element: Element; Args: { Positional: [(element: any) => void] } }>(
  (element, [capture]) => {
    capture(element);
    return () => capture(null);
  },
);
