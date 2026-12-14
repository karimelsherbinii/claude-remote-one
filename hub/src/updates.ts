// Messages the manager sends on its own (a session finished, a session needs
// the owner, another session wrote back), kept so the app can show them in chat
// with a voice note. Stored in hub/state/updates.json; only the newest are kept.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { HUB_DIR } from "./paths.js";

export type VoiceNoteStatus = "pending" | "ready" | "unavailable";

export interface ManagerUpdate {
  id: number;
  createdAt: string;
  text: string;
  voiceNote: VoiceNoteStatus;
}

export const STATE_DIR = join(HUB_DIR, "state");
const KEEP = 200;

export class UpdatesStore {
  private updates: ManagerUpdate[] = [];

  constructor(private readonly file = join(STATE_DIR, "updates.json")) {
    try {
      this.updates = JSON.parse(readFileSync(file, "utf8"));
    } catch {
      this.updates = [];
    }
  }

  add(text: string, voiceNote: VoiceNoteStatus): ManagerUpdate {
    const update: ManagerUpdate = {
      id: (this.updates.at(-1)?.id ?? 0) + 1,
      createdAt: new Date().toISOString(),
      text,
      voiceNote,
    };
    this.updates.push(update);
    this.updates = this.updates.slice(-KEEP);
    this.save();
    return update;
  }

  setVoiceNote(id: number, voiceNote: VoiceNoteStatus): void {
    const update = this.updates.find((u) => u.id === id);
    if (!update) return;
    update.voiceNote = voiceNote;
    this.save();
  }

  get(id: number): ManagerUpdate | undefined {
    return this.updates.find((u) => u.id === id);
  }

  /** Updates newer than `after`, oldest first; at most `limit` of the newest. */
  list(after = 0, limit = 20): ManagerUpdate[] {
    return this.updates.filter((u) => u.id > after).slice(-limit);
  }

  private save(): void {
    const dir = join(this.file, "..");
    if (!existsSync(dir)) mkdirSync(dir, { recursive: true });
    writeFileSync(this.file, JSON.stringify(this.updates, null, 2));
  }
}
