import type { ReactNode } from "react";

const SHOWN = 10;

// A release's notes, from the little Markdown they're written in: paragraphs, lists, `code`, **bold** and links.
export function Notes({ text }: { text: string }) {
  const blocks: { kind: "words" | "list" | "heading"; lines: string[] }[] = [];
  for (const line of text.split("\n")) {
    const last = blocks.at(-1);
    const item = /^\s*[-*] +(.*)$/.exec(line);
    if (/^#+ /.test(line)) blocks.push({ kind: "heading", lines: [line.replace(/^#+ /, "")] }, { kind: "words", lines: [] });
    else if (item && last?.kind === "list" && !/^[-*]/.test(line) && !last.lines.at(-1)!.endsWith(".")) last.lines[last.lines.length - 1] += ` ${line.trim()}`;
    else if (item) last?.kind === "list" ? last.lines.push(item[1]) : blocks.push({ kind: "list", lines: [item[1]] });
    else if (line.trim() === "") blocks.push({ kind: "words", lines: [] });
    else if (last && last.lines.length > 0) last.lines[last.lines.length - 1] += ` ${line.trim()}`;
    else if (last) last.lines.push(line.trim());
    else blocks.push({ kind: "words", lines: [line.trim()] });
  }
  return (
    <div className="notes">
      {blocks
        .filter((block) => block.lines.length > 0)
        .map((block, i) =>
          block.kind === "heading" ? (
            <h3 key={i}>{dressed(block.lines[0])}</h3>
          ) : block.kind === "words" ? (
            <p key={i}>{dressed(block.lines[0])}</p>
          ) : (
            <div key={i}>
              <ul>{items(block.lines.slice(0, SHOWN))}</ul>
              {block.lines.length > SHOWN && (
                <details>
                  <summary>{block.lines.length - SHOWN} more</summary>
                  <ul>{items(block.lines.slice(SHOWN))}</ul>
                </details>
              )}
            </div>
          ),
        )}
    </div>
  );
}

const items = (lines: string[]) => lines.map((line, i) => <li key={i}>{dressed(line)}</li>);

function dressed(line: string): ReactNode[] {
  return line.split(/(`[^`]+`|\*\*[^*]+\*\*|\[[^\]]+\]\(https:\/\/[^)\s]+\))/).map((part, i) => {
    if (part.startsWith("`") && part.length > 2) return <code key={i}>{part.slice(1, -1)}</code>;
    if (part.startsWith("**") && part.length > 4) return <strong key={i}>{part.slice(2, -2)}</strong>;
    const link = /^\[([^\]]+)\]\((https:\/\/[^)\s]+)\)$/.exec(part);
    return link ? (
      <a key={i} href={link[2]}>
        {link[1]}
      </a>
    ) : (
      part
    );
  });
}
