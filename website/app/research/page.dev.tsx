import type { Metadata } from "next";
import { ResearchTree } from "@/components/ResearchTree";

export const metadata: Metadata = { title: "Research", robots: { index: false, follow: false } };

// It's for planning, and names everything the game keeps secret, so it's only there while the site's being worked on (.dev).
export default function Research() {
  return (
    <main id="main">
      <ResearchTree />
    </main>
  );
}
