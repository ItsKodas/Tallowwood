import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import type { ReactNode } from "react";
import "@fontsource-variable/overpass/wght.css";
import "./globals.css";
import { Footer } from "@/components/Footer";
import { Header } from "@/components/Header";
import { EVEN } from "@/lib/even";
import { SITE, sharing } from "@/lib/site";

// The game's own letters, made into fonts by art/letters.py.
const words = localFont({ src: "./fonts/words.woff2", variable: "--words", display: "block", adjustFontFallback: false });
const sign = localFont({ src: "./fonts/sign.woff2", variable: "--sign", display: "block", adjustFontFallback: false });
const signBig = localFont({ src: "./fonts/sign-big.woff2", variable: "--sign-big", display: "block", adjustFontFallback: false });

export const metadata: Metadata = {
  metadataBase: new URL(SITE.url),
  title: { default: "Tallowwood: a co-op truck stop game set in Queensland", template: "%s | Tallowwood" },
  description: SITE.description,
  applicationName: SITE.name,
  authors: [{ name: SITE.maker, url: SITE.github }],
  creator: SITE.maker,
  category: "games",
  openGraph: sharing({ title: SITE.name, description: SITE.description, url: "/" }),
  twitter: { card: "summary_large_image" },
  robots: { index: true, follow: true, googleBot: { "max-image-preview": "large", "max-snippet": -1, "max-video-preview": -1 } },
};

export const viewport: Viewport = { themeColor: "#2a2438", colorScheme: "dark" };

export default function Layout({ children }: { children: ReactNode }) {
  return (
    <html lang="en-AU" className={`${words.variable} ${sign.variable} ${signBig.variable}`} suppressHydrationWarning>
      <body>
        <script dangerouslySetInnerHTML={{ __html: EVEN }} />
        <Header />
        {children}
        <Footer />
      </body>
    </html>
  );
}
