// The name the owner gives the manager ("اسمك كذا"), shown in the app's header
// and used by the manager for itself. Kept in hub/state/assistant.json.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { HUB_DIR } from "./paths.js";

export const DEFAULT_ASSISTANT_NAME = "المدير";
const FILE = join(HUB_DIR, "state", "assistant.json");

/** A usable name: trimmed, no quotes or brackets, 1–30 characters. */
export function cleanAssistantName(name: string): string | null {
  const cleaned = name.replace(/["'«»<>{}\[\]`]/g, "").replace(/\s+/g, " ").trim();
  return cleaned.length >= 1 && cleaned.length <= 30 ? cleaned : null;
}

export function readAssistantName(file = FILE): string {
  try {
    return cleanAssistantName(JSON.parse(readFileSync(file, "utf8")).name ?? "") ?? DEFAULT_ASSISTANT_NAME;
  } catch {
    return DEFAULT_ASSISTANT_NAME;
  }
}

export function writeAssistantName(name: string, file = FILE): string | null {
  const cleaned = cleanAssistantName(name);
  if (!cleaned) return null;
  const dir = join(file, "..");
  if (!existsSync(dir)) mkdirSync(dir, { recursive: true });
  writeFileSync(file, JSON.stringify({ name: cleaned }, null, 2));
  return cleaned;
}
