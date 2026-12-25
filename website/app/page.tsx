import type { Metadata } from "next";
import { Facts } from "@/components/Facts";
import { Sign } from "@/components/Sign";
import { SteamSign } from "@/components/SteamSign";
import { TitleScene } from "@/components/TitleScene";
import { Trailer } from "@/components/Trailer";
import { NARROW } from "@/lib/even";
import { latest, megabytes, spoken } from "@/lib/releases";
import { SITE, sharing } from "@/lib/site";
import { onSteam } from "@/lib/steam";
import { INSTALL, PLAYED, QUESTIONS, TOGETHER } from "@/lib/words";

export const metadata: Metadata = { alternates: { canonical: "/" }, openGraph: sharing({ title: "Tallowwood", description: SITE.description, url: "/" }) };
export const revalidate = 600;

export default async function Home() {
  const [release, steam] = await Promise.all([latest(), onSteam()]);
  const size = release.download ? megabytes(release.download.bytes) : null;
  const questions = QUESTIONS({ version: release.version, size, steam });

  return (
    <main id="main">
      <Facts
        of={[
          { "@type": "WebSite", "@id": `${SITE.url}/#site`, url: SITE.url, name: SITE.name, inLanguage: "en-AU" },
          {
            "@type": ["VideoGame", "SoftwareApplication"],
            "@id": `${SITE.url}/#game`,
            name: SITE.name,
            url: SITE.url,
            description: SITE.description,
            image: [`${SITE.url}/share.png`, ...PLAYED.map((one) => `${SITE.url}/shots/${one.shot}.webp`)],
            author: { "@type": "Person", name: SITE.maker, url: SITE.github },
            genre: ["Simulation", "Farming", "Management", "Cooperative"],
            gamePlatform: "PC",
            operatingSystem: "Windows",
            applicationCategory: "GameApplication",
            playMode: ["SinglePlayer", "CoOp"],
            numberOfPlayers: { "@type": "QuantitativeValue", minValue: 1, maxValue: SITE.players },
            inLanguage: "en-AU",
            softwareVersion: release.version,
            dateModified: release.day,
            downloadUrl: release.download?.url ?? SITE.newest,
            releaseNotes: `${SITE.url}/whats-new`,
            offers: { "@type": "Offer", price: 0, priceCurrency: "AUD", availability: "https://schema.org/InStock", url: SITE.url },
          },
          {
            "@type": "VideoObject",
            name: "Tallowwood trailer",
            description: "A bit over a minute of Tallowwood being played, from clearing the bush to feeding the dusk rush.",
            thumbnailUrl: `${SITE.url}/shots/open.webp`,
            contentUrl: `${SITE.url}/video/tallowwood-trailer.mp4`,
            uploadDate: "2026-12-25T00:00:00+10:00",
            duration: "PT1M18S",
          },
          {
            "@type": "FAQPage",
            mainEntity: questions.map(([name, text]) => ({ "@type": "Question", name, acceptedAnswer: { "@type": "Answer", text } })),
          },
        ]}
      />

      {/* What's there until the title screen moves. */}
      <link rel="preload" as="image" href="/art/still_tall.webp" media={NARROW} fetchPriority="high" />
      <link rel="preload" as="image" href="/art/still.webp" media="(orientation: landscape) and (min-width: 600.02px)" fetchPriority="high" />

      <section className="title">
        <TitleScene />
        <div className="name">
          <h1>
          <span className="unseen">Tallowwood</span>
          <picture>
            <source media={NARROW} srcSet="/art/name_stacked.webp" width={188} height={78} />
            <img src="/art/name.webp" alt="" width={317} height={35} fetchPriority="high" />
          </picture>
          </h1>
          <p className="tagline">{SITE.tagline}</p>
        </div>
        <div className="title-low">
          <div className="signs">
            <Sign href={SITE.newest} note={`version ${release.version} for Windows, on GitHub`}>
              Play now
            </Sign>
            <SteamSign state={steam} />
          </div>
          <p className="small-print">
            Free early version {release.version} for Windows{size && `, ${size}`}. <a href="#install">How to install it</a>
          </p>
        </div>
      </section>

      <section className="lead">
        <h2>The motorway took the traffic. You&rsquo;re bringing it back.</h2>
        <p>
          There&rsquo;s a quiet two-lane highway running through gum forest, somewhere between Brisbane and the Sunshine Coast, and a patch of
          bush beside it that&rsquo;s yours. What you put there is up to you and your friends.
        </p>
      </section>

      <div className="played">
        {PLAYED.map((one) => (
          <section key={one.shot} className={`shot shot-${one.side}`}>
            <div className="frame">
              <img src={`/shots/${one.shot}.webp`} alt={one.alt} width={640} height={360} loading="lazy" decoding="async" />
            </div>
            <div className="box">
              <h2>{one.title}</h2>
              <p>{one.words}</p>
            </div>
          </section>
        ))}
      </div>

      <section className="together">
        <h2>Better with your mates</h2>
        <dl>
          {TOGETHER.map(([title, words]) => (
            <div key={title}>
              <dt>{title}</dt>
              <dd>{words}</dd>
            </div>
          ))}
        </dl>
      </section>

      <section className="watch" aria-label="Trailer">
        <Trailer />
      </section>

      <section className="questions" id="questions">
        <h2>Questions</h2>
        <div>
          {questions.map(([question, answer]) => (
            <details key={question}>
              <summary>{question}</summary>
              {/* Browsers open the question when a link points inside it. */}
              <p id={question === INSTALL ? "install" : undefined}>{answer}</p>
            </details>
          ))}
        </div>
      </section>

      <section className="last">
        <h2>There&rsquo;s a car slowing down</h2>
        <div className="signs">
          <Sign href={SITE.newest} note={`version ${release.version} for Windows, on GitHub`}>
            Play now
          </Sign>
          <Sign href="/roadmap">Roadmap</Sign>
        </div>
        <p className="small-print">
          Version {release.version} came out on {spoken(release.day)}.
        </p>
      </section>
    </main>
  );
}
