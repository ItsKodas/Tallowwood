import type { OnSteam } from "@/lib/steam";
import { SITE } from "@/lib/site";
import { Sign } from "./Sign";

// Grey until Steam's page can be seen, the way the game shows what can't be pressed yet.
export function SteamSign({ state, small }: { state: OnSteam; small?: boolean }) {
  if (state === "hidden") {
    return (
      <p className={small ? "sign sign-small sign-cant" : "sign sign-cant"}>
        <span>Steam 1 Feb</span>
      </p>
    );
  }
  return (
    <Sign href={SITE.steam} small={small} note="opens the Steam store">
      {state === "out" ? "Get on Steam" : "Wishlist it"}
    </Sign>
  );
}
