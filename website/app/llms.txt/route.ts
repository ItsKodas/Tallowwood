import { latest, megabytes, spoken } from "@/lib/releases";
import { PAGES, SITE, at } from "@/lib/site";
import { onSteam } from "@/lib/steam";
import { PLAYED, QUESTIONS, TOGETHER, road } from "@/lib/words";

export const revalidate = 600;

// The whole site as plain words, for anything that would rather read than look.
export async function GET() {
  const [release, steam] = await Promise.all([latest(), onSteam()]);
  const size = release.download ? megabytes(release.download.bytes) : null;
  const text = [
    `# ${SITE.name}`,
    `> ${SITE.description}`,
    `Newest version: ${release.version} (${spoken(release.day)}), free for Windows. Download: ${SITE.newest}`,
    `Steam: ${steam === "out" ? "in early access" : `early access planned for ${SITE.steamDay}`}, app ${SITE.steamId}.${steam === "hidden" ? "" : ` ${SITE.steam}`}`,
    "## Pages",
    PAGES.map((page) => `- [${page.name}](${at(page.href)})`).join("\n"),
    "## What it is",
    [...PLAYED.map((one) => [one.title, one.words]), ...TOGETHER].map(([title, words]) => `- ${title}. ${words}`).join("\n"),
    "## Roadmap",
    ...road(steam).map((stop) => [`### ${stop.sign}`, stop.intro, ...stop.list.map(([name, words]) => `- ${name}: ${words}`)].join("\n")),
    "## Questions",
    ...QUESTIONS({ version: release.version, size, steam }).map(([question, answer]) => `### ${question}\n${answer}`),
    SITE.country,
  ].join("\n\n");
  return new Response(text + "\n", { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
