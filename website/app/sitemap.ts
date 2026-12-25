import type { MetadataRoute } from "next";
import { latest } from "@/lib/releases";
import { SITE, at, shot } from "@/lib/site";
import { PLAYED } from "@/lib/words";

export const revalidate = 600;

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const { day } = await latest();
  return [
    { url: at("/"), lastModified: day, priority: 1, images: PLAYED.map((one) => `${SITE.url}${shot(one.shot)}`) },
    { url: at("/roadmap"), priority: 0.8 },
    { url: at("/research"), priority: 0.6 },
    { url: at("/whats-new"), lastModified: day, priority: 0.7 },
  ];
}
