import { readFile } from "node:fs/promises";
import path from "node:path";
import { SITE } from "./site";

export type Release = {
  version: string;
  // The day it came out, as 2026-12-22.
  day: string;
  notes: string;
  page: string;
  download: { url: string; bytes: number } | null;
};

type FromGitHub = {
  tag_name: string;
  html_url: string;
  published_at: string;
  body: string | null;
  draft: boolean;
  prerelease: boolean;
  assets: { name: string; browser_download_url: string; size: number }[];
};

const API = "https://api.github.com/repos/ItsKodas/Tallowwood/releases?per_page=50";
const TEN_MINUTES = 600;

// The day it was where the game's made.
const DAY = new Intl.DateTimeFormat("en-CA", { timeZone: "Australia/Brisbane" });

// Every release, newest first. They're read from GitHub, so a new one shows up here by itself. If GitHub can't be reached
// once the site's running, this fails on purpose, and Next leaves the last good page up. Only when the site's being built, or
// worked on, is it what came with the site.
export async function releases(): Promise<Release[]> {
  try {
    const answer = await fetch(API, {
      headers: { Accept: "application/vnd.github+json", "User-Agent": "tallowwood-website" },
      next: { revalidate: TEN_MINUTES },
      signal: AbortSignal.timeout(6000),
    });
    if (!answer.ok) throw new Error(`GitHub said ${answer.status}`);
    const found = ((await answer.json()) as FromGitHub[]).filter((one) => !one.draft && !one.prerelease).map(read);
    if (found.length > 0) return found.sort((a, b) => byVersion(b.version, a.version));
    throw new Error("GitHub had no releases");
  } catch (problem) {
    if (process.env.NODE_ENV === "production" && process.env.NEXT_PHASE !== "phase-production-build") throw problem;
    console.warn("Reading the releases from GitHub didn't work, so using the ones that came with the site.", problem);
  }
  return kept();
}

const byVersion = (a: string, b: string) => a.localeCompare(b, "en", { numeric: true });

export async function latest(): Promise<Release> {
  return (await releases())[0];
}

function read(one: FromGitHub): Release {
  const zip = one.assets.find((asset) => /windows\.zip$/i.test(asset.name));
  return {
    version: one.tag_name.replace(/^v/, ""),
    day: DAY.format(new Date(one.published_at)),
    notes: (one.body ?? "").replaceAll("\r\n", "\n"),
    page: one.html_url,
    download: zip ? { url: zip.browser_download_url, bytes: zip.size } : null,
  };
}

// The game's own changelog, copied here from game/CHANGELOG.md.
async function kept(): Promise<Release[]> {
  const text = (await readFile(path.join(process.cwd(), "content", "changelog.md"), "utf8")).replaceAll("\r\n", "\n");
  const out: Release[] = [];
  for (const part of text.split(/^## /m).slice(1)) {
    const heading = /^(\d+\.\d+\.\d+) \((\d+) (\w+) (\d{4})\)\n/.exec(part);
    if (!heading) continue;
    const [whole, version, day, month, year] = heading;
    const when = new Date(`${day} ${month} ${year} 12:00 UTC`);
    out.push({
      version,
      day: when.toISOString().slice(0, 10),
      notes: part.slice(whole.length).trim(),
      page: `${SITE.releases}/tag/v${version}`,
      download: null,
    });
  }
  return out;
}

export const megabytes = (bytes: number) => `${Math.round(bytes / 1_000_000)} MB`;

const LONG_DAY = new Intl.DateTimeFormat("en-AU", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
export const spoken = (day: string) => LONG_DAY.format(new Date(`${day}T00:00:00Z`));
