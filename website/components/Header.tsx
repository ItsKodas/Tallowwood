"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { PAGES } from "@/lib/site";

// Research is only there while working on the site, so a build has no link to it.
const LINKS = process.env.NODE_ENV === "development" ? [...PAGES.slice(0, 2), { href: "/research", name: "Research" }, ...PAGES.slice(2)] : PAGES;

export function Header() {
  const here = usePathname();
  return (
    <header className={here === "/" ? "top top-over" : "top"}>
      <a className="skip" href="#main">
        Skip to the page
      </a>
      <nav aria-label="Pages">
        {LINKS.map((page) => (
          <Link key={page.href} href={page.href} aria-current={here === page.href ? "page" : undefined}>
            {page.name}
          </Link>
        ))}
      </nav>
    </header>
  );
}
