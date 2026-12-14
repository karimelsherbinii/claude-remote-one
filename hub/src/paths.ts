import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export const HUB_DIR = join(dirname(fileURLToPath(import.meta.url)), "..");
export const MANAGER_HOME_NAME = "manager-home";
export const MANAGER_HOME = join(HUB_DIR, MANAGER_HOME_NAME);
/** Pictures the owner sends on WhatsApp, inside the manager's folder so it may read them. */
export const WHATSAPP_IMAGES_DIR = "whatsapp-images";
