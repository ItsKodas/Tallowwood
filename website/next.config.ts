import type { NextConfig } from "next";

const config: NextConfig = {
  // A small server of its own, for Docker.
  output: "standalone",
  // This folder is a whole project, inside the game's.
  outputFileTracingRoot: import.meta.dirname,
  outputFileTracingIncludes: { "/*": ["./content/**"] },
  turbopack: { root: import.meta.dirname },
  poweredByHeader: false,
  // Pages called .dev are only for working on the site: a build leaves them out, and everything only they use.
  pageExtensions: process.env.NODE_ENV === "development" ? ["dev.tsx", "dev.ts", "tsx", "ts"] : ["tsx", "ts"],
  async headers() {
    return [
      {
        source: "/(.*)",
        headers: [
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
          { key: "X-Frame-Options", value: "SAMEORIGIN" },
        ],
      },
      {
        source: "/:folder(art|shots|video)/:file*",
        headers: [{ key: "Cache-Control", value: "public, max-age=86400, stale-while-revalidate=86400" }],
      },
    ];
  },
};

export default config;
