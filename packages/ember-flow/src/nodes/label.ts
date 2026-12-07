/** The built-in nodes render `data.label` when it is a string or number. */
export function labelOf(data: Record<string, unknown> | undefined): string | undefined {
  const label = data?.['label'];
  return typeof label === 'string' || typeof label === 'number' ? String(label) : undefined;
}
