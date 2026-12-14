// Who the hub works for, from hub/.env:
//   OWNER_NAME=Sam            how the manager calls its owner (default "the owner")
//   OWNER_NAME_AR=سام          optional: the name in Arabic script, used in Arabic
//                             speech and as the only right spelling
// Read on every call, not at import: server.ts loads .env after the imports run.

const DEFAULT_NAME = "the owner";

/** The owner's name as written in English prompts and logs. */
export function ownerName(): string {
  return process.env.OWNER_NAME?.trim() || DEFAULT_NAME;
}

/** The owner's name in Arabic script, or null when it is not set. */
export function ownerNameArabic(): string | null {
  return process.env.OWNER_NAME_AR?.trim() || null;
}

/** "Sam" → "Sam's"; the default → "the owner's". */
export function ownerPossessive(): string {
  const name = ownerName();
  return /s$/i.test(name) ? `${name}'` : `${name}'s`;
}

/** The prompt line that fixes the Arabic spelling of the owner's name, or "" without one. */
export function arabicSpellingRule(): string {
  const arabic = ownerNameArabic();
  if (!arabic) return "";
  return `${ownerPossessive()} name in Arabic is written ${arabic}, never any other spelling (no shorter or similar-looking variant). Use ${arabic} whenever you write or say it in Arabic.\n`;
}

/** «يا <name>» when the Arabic name is set, so a greeting can address the owner; else "". */
export function arabicVocative(): string {
  const arabic = ownerNameArabic();
  return arabic ? ` يا ${arabic}` : "";
}
