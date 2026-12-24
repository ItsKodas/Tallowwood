"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { PAGES } from "@/lib/site";

export function Header() {
  const here = usePathname();
  return (
    <header className={here === "/" ? "top top-over" : "top"}>
      <a className="skip" href="#main">
        Skip to the page
      </a>
      <nav aria-label="Pages">
        {PAGES.map((page) => (
          <Link key={page.href} href={page.href} aria-current={here === page.href ? "page" : undefined}>
            {page.name}
          </Link>
        ))}
      </nav>
    </header>
  );
}
