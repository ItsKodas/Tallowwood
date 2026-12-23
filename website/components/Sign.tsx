import Link from "next/link";
import type { ReactNode } from "react";

type Props = { href: string; children: ReactNode; small?: boolean; note?: string };

// A road sign you can press, like the ones on the game's title screen.
export function Sign({ href, children, small, note }: Props) {
  const className = small ? "sign sign-small" : "sign";
  const inside = (
    <>
      <span>{children}</span>
      {note && <span className="unseen"> ({note})</span>}
    </>
  );
  return href.startsWith("/") || href.startsWith("#") ? (
    <Link className={className} href={href}>
      {inside}
    </Link>
  ) : (
    <a className={className} href={href}>
      {inside}
    </a>
  );
}
