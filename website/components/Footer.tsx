import { SITE } from "@/lib/site";

export function Footer() {
  return (
    <footer className="foot">
      <p>{SITE.country}</p>
      <p>
        Tallowwood is made by {SITE.maker}. <a href={SITE.github}>See it on GitHub</a>
      </p>
    </footer>
  );
}
