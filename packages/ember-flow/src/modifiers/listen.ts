import { modifier } from 'ember-modifier';

export type Listeners = Partial<{ [K in keyof HTMLElementEventMap]: (event: HTMLElementEventMap[K]) => void }>;

/**
 * Adds several event listeners with one modifier. A node or edge has many listeners; one
 * `{{on}}` each would add a reference and tags per listener to every element, all of which are
 * revalidated on every render. Pass an object that does not change (a class field).
 */
const listen = modifier<{ Element: Element; Args: { Positional: [listeners: Listeners] } }>((element, [listeners]) => {
  const entries = Object.entries(listeners) as [string, EventListener][];
  for (const [name, handler] of entries) element.addEventListener(name, handler);
  return () => {
    for (const [name, handler] of entries) element.removeEventListener(name, handler);
  };
});

export default listen;
