// What search engines read about a page, as schema.org has it.
export function Facts({ of }: { of: object | object[] }) {
  const text = JSON.stringify({ "@context": "https://schema.org", "@graph": Array.isArray(of) ? of : [of] }).replaceAll("<", "\\u003c");
  return <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: text }} />;
}

export function wayTo(name: string, path: string) {
  return {
    "@type": "BreadcrumbList",
    itemListElement: [
      { "@type": "ListItem", position: 1, name: "Tallowwood", item: "https://tallowwood.dev" },
      { "@type": "ListItem", position: 2, name, item: `https://tallowwood.dev${path}` },
    ],
  };
}
