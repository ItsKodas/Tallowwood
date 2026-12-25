import type { Metadata } from "next";
import { Facts, wayTo } from "@/components/Facts";
import { SteamSign } from "@/components/SteamSign";
import { onSteam } from "@/lib/steam";
import { sharing } from "@/lib/site";
import { road } from "@/lib/words";

const description = "What's in Tallowwood now and what's coming next: regulars and big nights, nine chapters from a roadside stall to a cannery, and early access on Steam.";

export const metadata: Metadata = {
  title: "Roadmap",
  description,
  alternates: { canonical: "/roadmap" },
  openGraph: sharing({ title: "The road ahead for Tallowwood", description, url: "/roadmap" }),
};
export const revalidate = 600;

export default async function Roadmap() {
  const steam = await onSteam();
  return (
    <main id="main">
      <Facts of={wayTo("Roadmap", "/roadmap")} />
      <div className="page-top">
        <h1>The road ahead</h1>
        <p>What&rsquo;s in the game, what I&rsquo;m working on, and where I&rsquo;d like to take it. Plans change once people play, so think of the far end as a direction.</p>
      </div>
      <div className="on-grass">
        <ol className="stops">
          {road(steam).map((stop) => (
            <li key={stop.sign} className="stop">
              <div className={stop.look === "steam" ? "sign board board-steam" : "sign board"}>
                <h2>{stop.sign}</h2>
              </div>
              <div className="box">
                <p>{stop.intro}</p>
                {stop.list.length > 0 && (
                  <dl>
                    {stop.list.map(([name, words]) => (
                      <div key={name}>
                        <dt>{name}</dt>
                        <dd>{words}</dd>
                      </div>
                    ))}
                  </dl>
                )}
                {stop.look === "steam" && steam !== "hidden" && (
                  <div style={{ marginTop: 20 }}>
                    <SteamSign state={steam} small />
                  </div>
                )}
              </div>
            </li>
          ))}
        </ol>
      </div>
    </main>
  );
}
