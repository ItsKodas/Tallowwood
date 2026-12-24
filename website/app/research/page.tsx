import type { Metadata } from "next";
import { Facts, wayTo } from "@/components/Facts";
import { ResearchTree } from "@/components/ResearchTree";
import { sharing } from "@/lib/site";

const description = "The plan for Tallowwood's nine research chapters, from a stall by the road to a cannery, and what each step unlocks.";

export const metadata: Metadata = {
  title: "Research",
  description,
  alternates: { canonical: "/research" },
  openGraph: sharing({ title: "Research in Tallowwood", description, url: "/research" }),
};

export default function Research() {
  return (
    <main id="main">
      <Facts of={wayTo("Research", "/research")} />
      <ResearchTree />
    </main>
  );
}
