import { SITE } from "./site";

export type OnSteam = "hidden" | "coming" | "out";

// The last thing Steam said, for when it can't be asked. Before it's said anything, the day it's planned for decides.
let last: OnSteam | null = null;
const guess = (): OnSteam => last ?? (Date.now() < Date.parse(`${SITE.steamDate}T00:00:00+10:00`) ? "hidden" : "coming");

// Whether Steam's page can be seen yet, and whether the game's out there. Until Valve lets the page be seen, Steam answers
// that there's no such game. The buttons follow this by themselves.
export async function onSteam(): Promise<OnSteam> {
  try {
    const answer = await fetch(`https://store.steampowered.com/api/appdetails?appids=${SITE.steamId}&filters=basic,release_date`, {
      next: { revalidate: 1800 },
      signal: AbortSignal.timeout(6000),
    });
    if (!answer.ok) return guess();
    const found = (await answer.json())?.[SITE.steamId];
    if (!found) return guess();
    last = !found.success ? "hidden" : found.data?.release_date?.coming_soon === false ? "out" : "coming";
    return last;
  } catch {
    return guess();
  }
}
