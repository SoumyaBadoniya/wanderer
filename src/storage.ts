import type { UserProgress, Destination, Adventure } from "./types";

const PROGRESS_KEY = "explorequest.progress.v1";
const DEST_KEY = "explorequest.destinations.v1";
const ADV_KEY = "explorequest.adventures.v1";

export const defaultProgress: UserProgress = { points: 0, completed: [], displayName: "Explorer" };

export function loadProgress(): UserProgress {
  try { return { ...defaultProgress, ...JSON.parse(localStorage.getItem(PROGRESS_KEY) || "{}") }; }
  catch { return defaultProgress; }
}
export function saveProgress(value: UserProgress) { localStorage.setItem(PROGRESS_KEY, JSON.stringify(value)); }
export async function loadSeed<T>(path: string): Promise<T> {
  const response = await fetch(path);
  if (!response.ok) throw new Error(`Unable to load ${path}`);
  return response.json() as Promise<T>;
}
export function loadAdminData<T>(key: string, fallback: T): T {
  try { const raw = localStorage.getItem(key); return raw ? JSON.parse(raw) as T : fallback; } catch { return fallback; }
}
export function saveAdminData(destinations: Destination[], adventures: Adventure[]) {
  localStorage.setItem(DEST_KEY, JSON.stringify(destinations));
  localStorage.setItem(ADV_KEY, JSON.stringify(adventures));
}
export function exportAdminData(destinations: Destination[], adventures: Adventure[]) {
  const blob = new Blob([JSON.stringify({ destinations, adventures }, null, 2)], { type: "application/json" });
  const url = URL.createObjectURL(blob); const a = document.createElement("a");
  a.href = url; a.download = "explorequest-content.json"; a.click(); URL.revokeObjectURL(url);
}
export function importAdminData(file: File): Promise<{destinations:Destination[]; adventures:Adventure[]}> {
  return file.text().then(text => {
    const parsed = JSON.parse(text);
    if (!Array.isArray(parsed.destinations) || !Array.isArray(parsed.adventures)) throw new Error("JSON must contain destinations[] and adventures[]");
    return parsed;
  });
}
export const storageKeys = { DEST_KEY, ADV_KEY };