/**
 * Attribute values for {@link applyAttrs}: a string sets the attribute, `null`/`undefined` removes it.
 */
export type Attrs = Record<string, string | null | undefined>;

/**
 * Sets the attributes of `next` that differ from `prev` (removing those that are now empty) and
 * returns `next`, to pass as `prev` on the following call.
 *
 * Why: in a template every dynamic attribute is a reference with its own tag, and Glimmer revalidates
 * every tag of every rendered node and edge after *any* tracked change (dragging one node is a
 * change). Elements rendered a thousand times set their attributes from one modifier instead: one
 * tag per element, over the few tracked values the modifier reads.
 */
export function applyAttrs(element: Element, prev: Attrs | null, next: Attrs): Attrs {
  for (const [name, value] of Object.entries(next)) {
    if (prev && prev[name] === value) continue;
    if (value === null || value === undefined) element.removeAttribute(name);
    else element.setAttribute(name, value);
  }
  if (prev) {
    for (const name of Object.keys(prev)) {
      if (!(name in next) && prev[name] != null) element.removeAttribute(name);
    }
  }
  return next;
}

/**
 * Adds the class tokens of `next` that `prev` lacked and removes those it no longer has, leaving
 * every other class alone (classes passed through `...attributes`). Returns the tokens set, to pass
 * as `prev` on the following call.
 */
export function applyClassTokens(element: Element, prev: Set<string> | null, next: string): Set<string> {
  const tokens = new Set(next.split(' ').filter(Boolean));
  if (prev) {
    for (const token of prev) if (!tokens.has(token)) element.classList.remove(token);
  }
  for (const token of tokens) if (!prev?.has(token)) element.classList.add(token);
  return tokens;
}
