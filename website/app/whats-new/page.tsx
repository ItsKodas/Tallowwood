import type { Metadata } from "next";
import { Facts, wayTo } from "@/components/Facts";
import { Notes } from "@/components/Notes";
import { releases, spoken } from "@/lib/releases";
import { sharing } from "@/lib/site";

const description = "Every release of Tallowwood and what changed in it, newest first.";

export const metadata: Metadata = {
  title: "What's new",
  description,
  alternates: { canonical: "/whats-new" },
  openGraph: sharing({ title: "What's new in Tallowwood", description, url: "/whats-new" }),
};
export const revalidate = 600;

export default async function WhatsNew() {
  const all = await releases();
  return (
    <main id="main">
      <Facts of={wayTo("What's new", "/whats-new")} />
      <div className="page-top">
        <h1>What&rsquo;s new</h1>
        <p>Every release, newest first. Everyone playing together needs the same version, and the title screen says which one you&rsquo;ve got. It was called Dusk One until 0.4.1.</p>
      </div>
      <div className="news">
        {all.map((one) => (
          <article key={one.version} className="release" id={`v${one.version}`}>
            <div>
              <h2>
                <a href={`#v${one.version}`}>{one.version}</a>
              </h2>
              <p className="when">
                <time dateTime={one.day}>{spoken(one.day)}</time>
              </p>
              <p className="when">
                <a href={one.page}>
                  Get it on GitHub<span className="unseen"> (version {one.version})</span>
                </a>
              </p>
            </div>
            <Notes text={one.notes} />
          </article>
        ))}
      </div>
    </main>
  );
}
