/**
 * Iterates a tracked map's values so the caller is invalidated when any entry changes, not only
 * when keys are added or removed. Ember 6.x's `trackedMap` dirties just the key's tag when an
 * existing key is `set`, and `values()` consumes only the collection tag; `get(key)` consumes the
 * key's tag, so going through `keys()` + `get()` tracks both on every Ember version.
 */
export function trackedValues<K, V>(map: Map<K, V>): V[] {
  const out: V[] = [];
  for (const key of map.keys()) out.push(map.get(key) as V);
  return out;
}
