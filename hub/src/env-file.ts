// Small edits to hub/.env that must keep every other setting in it.

/** The .env text with HUB_TOKEN set: an empty `HUB_TOKEN=` line is filled, else the line is added first. */
export function withToken(envText: string, token: string): string {
  if (/^HUB_TOKEN=[ \t]*$/m.test(envText)) return envText.replace(/^HUB_TOKEN=[ \t]*$/m, `HUB_TOKEN=${token}`);
  return `HUB_TOKEN=${token}\n${envText}`;
}
