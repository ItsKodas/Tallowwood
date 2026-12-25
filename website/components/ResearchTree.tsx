"use client";

import { type CSSProperties, memo, useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { route } from "@/lib/links";
import { PICTURES } from "@/lib/pictures";
import { CHAPTERS, type Placed, placed, takes } from "@/lib/research";

// The game's own colours for its branches, with one more for the staff.
const COLORS = ["#f2c14e", "#7fcfc4", "#ff8a75", "#d9a074", "#8fd694", "#e2703a", "#8fb4d9", "#cf9fe0"];
const TICK = ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."];
const STATES = [
  ["game", "In the game"],
  ["loose", "In the game, no research step of its own"],
  ["part", "Some of it's in the game"],
  ["planned", "Planned"],
] as const;
const TREES = CHAPTERS.map(placed);

// How far apart links run, and the room that takes under a row and between branches.
const LANE = 7;
const gapSize = (count: number) => Math.max(20, count * LANE + 13);
const gutterSize = (count: number) => Math.max(22, count * LANE + 13);

// Whoever closes the panel with the keyboard carries on from the step they picked.
const back = () => document.querySelector<HTMLElement>('.step[aria-pressed="true"]')?.focus({ preventScroll: true });

// How long a chapter takes to open or close, in milliseconds.
const GROW = 400;
// How tall a picture's room is in the grid of what a step unlocks.
const ROOM = 68;

const count = (all: Map<string, Placed>, state: string) => [...all.values()].filter((one) => (one.at ?? "planned") === state).length;
const color = (of: string) => ({ "--c": of }) as CSSProperties;

function Tick() {
  return (
    <svg className="tick" viewBox="0 0 7 6" shapeRendering="crispEdges" aria-hidden="true">
      {TICK.flatMap((row, y) => [...row].map((dot, x) => dot === "#" && <rect key={`${x} ${y}`} x={x} y={y} width="1" height="1" />))}
    </svg>
  );
}

type TreeProps = {
  at: number;
  picked: string;
  setPicked: (name: string) => void;
  isEvery: boolean;
  setIsEvery: (is: boolean) => void;
};

// A chapter's tree, and the step that's picked. All nine are there at once, so only one that changes is drawn again.
const Tree = memo(function Tree({ at, picked, setPicked, isEvery, setIsEvery }: TreeProps) {
  const [lines, setLines] = useState<{ from: string; to: string; d: string; tip: string; isBranch: boolean }[]>([]);
  const tree = useRef<HTMLDivElement>(null);

  const chapter = CHAPTERS[at];
  const all = TREES[at];
  const routes = useMemo(() => route(all, chapter.branches.length), [all, chapter]);
  const chain = useMemo(() => takes(all, picked), [all, picked]);
  const step = all.get(picked);
  const inside = step ? step.gives.filter((name) => chapter.benches.includes(name) && !step.now?.includes(name)) : [];

  // Links leave the line under a step, run along that gap, then down beside the branch that needs it.
  useLayoutEffect(() => {
    const draw = () => {
      const box = tree.current?.getBoundingClientRect();
      if (!box) return;
      const card = (name: string) => {
        const rect = tree.current!.querySelector(`[data-step="${CSS.escape(name)}"]`)!.getBoundingClientRect();
        return { left: Math.round(rect.left - box.left), right: Math.round(rect.right - box.left), top: Math.round(rect.top - box.top), bottom: Math.round(rect.bottom - box.top) };
      };
      const lane = (count: number, size: number, at: number) => Math.round((size - (count - 1) * LANE) / 2) + at * LANE + 0.5;
      const out: typeof lines = [];
      for (const [name, { after }] of all) {
        if (!after) continue;
        const { left, right, top } = card(name);
        out.push({ from: after, to: name, d: `M${Math.round((left + right) / 2) + 0.5} ${card(after).bottom}V${top}`, tip: "", isBranch: true });
      }
      for (const link of routes.links) {
        const from = card(link.from);
        const to = card(link.to);
        const along = from.bottom + lane(routes.gaps[link.gap], gapSize(routes.gaps[link.gap]), link.along);
        const size = gutterSize(routes.gutters[link.gutter]);
        const beside = (link.goesRight ? to.left - size : to.right) + lane(routes.gutters[link.gutter], size, link.beside);
        const into = to.bottom - (link.goesRight ? 19 : 31) + 0.5;
        const [edge, back] = link.goesRight ? [to.left, 1] : [to.right, -1];
        out.push({
          from: link.from,
          to: link.to,
          d: `M${Math.round((from.left + from.right) / 2) + 0.5} ${from.bottom}V${along}H${beside}V${into}H${edge}`,
          tip: `M${edge - 6 * back} ${into - 4.5}h${3 * back}v3h${3 * back}v3h${-3 * back}v3h${-3 * back}z`,
          isBranch: false,
        });
      }
      setLines(out);
    };
    draw();
    const watch = new ResizeObserver(draw);
    if (tree.current) watch.observe(tree.current);
    return () => watch.disconnect();
  }, [all, routes]);

  const branches = new Set([...chain].map((name) => all.get(name)!.branch)).size;
  // Links from one step join up, and any others that cross keep a gap. Dimmed ones go first, so what a picked step takes is on top.
  const shown = lines.filter((line) => line.isBranch || isEvery || chain.has(line.to));
  const piles = [true, false].flatMap((isDim) =>
    [...all.values()].map((from) => ({
      key: `${from.name} ${isDim}`,
      color: isDim ? "#4a4360" : COLORS[from.branch],
      lines: shown.filter((line) => line.from === from.name && (picked !== "" && !chain.has(line.to)) === isDim),
    })),
  );
  const next = [...all.values()].filter((one) => picked && (one.after === picked || one.needs === picked));

  return (
    <div className="chapter-body">
      <ul className="states">
        {STATES.filter(([state]) => state !== "part" || count(all, state)).map(([state, words]) => (
          <li key={state} className={`is-${state}`}>
            {words}: {count(all, state)}
          </li>
        ))}
      </ul>
      <button type="button" className={isEvery ? "every on" : "every"} onClick={() => setIsEvery(!isEvery)}>
        {isEvery ? "Hide the links" : "Show every link"}
      </button>

      <div className="tree-scroll">
        <div className={picked ? "tree tree-picked" : "tree"} ref={tree} style={{ gridTemplateColumns: ["minmax(0, 1fr)", ...routes.gutters.map((count) => `${gutterSize(count)}px minmax(0, 1fr)`)].join(" ") }}>
          {chapter.branches.map((branch, n) => (
            <div key={branch.name} className="branch" style={{ ...color(COLORS[n]), gridColumn: n * 2 + 1 }}>
              <h3>
                <img src={`/art/tree/${branch.icon}.png`} alt="" width={13} height={13} />
                {branch.name}
              </h3>
              {branch.steps.map((one, row) => (
                <button
                  key={one.name}
                  type="button"
                  data-step={one.name}
                  className={`step is-${one.at ?? "planned"}${chain.has(one.name) ? " on" : ""}`}
                  style={{ marginTop: row ? gapSize(routes.gaps[row - 1]) : undefined }}
                  aria-pressed={one.name === picked}
                  onClick={() => setPicked(one.name === picked ? "" : one.name)}
                >
                  <b>{one.name}</b>
                  <span>{one.opens}</span>
                  {one.needs && (
                    <span className="needs" style={color(COLORS[all.get(one.needs)!.branch])}>
                      + {one.needs}
                    </span>
                  )}
                  {one.at === "game" && <Tick />}
                </button>
              ))}
            </div>
          ))}
          <svg className="links" aria-hidden="true" shapeRendering="crispEdges">
            {piles.map((pile) => (
              <g key={pile.key} style={color(pile.color)}>
                <path className="under" d={pile.lines.map((line) => line.d).join("")} />
                <path d={pile.lines.map((line) => line.d).join("")} />
                <path className="tip" d={pile.lines.map((line) => line.tip).join("")} />
              </g>
            ))}
          </svg>
        </div>
      </div>

      {step && (
        <aside className="about" aria-label={step.name} style={color(COLORS[step.branch])}>
          <div className="about-step">
            <h2>{step.name}</h2>
            <p>{step.opens}</p>
            {inside.length > 0 && <p>{inside.join(" and ")} only {inside.length > 1 ? "work" : "works"} in a building of {chapter.walls[0].toLowerCase()} or {chapter.walls[1].toLowerCase()}.</p>}
            {step.replaces && <p>Can replace: {step.replaces.map((name, i) => (i ? name.toLowerCase() : name)).join(", ")}. Anything old keeps working.</p>}
            <p className="about-links">{step.now ? `In the game so far: ${step.now.map((name, i) => (i ? name.toLowerCase() : name)).join(", ")}` : STATES.find(([state]) => state === (step.at ?? "planned"))![1]}.</p>
            <p className="about-links">
              Takes {chain.size} {chain.size === 1 ? "step" : "steps"} across {branches} {branches === 1 ? "branch" : "branches"}.
              {next.length > 0 && ` Leads to ${next.map((one) => one.name).join(", ")}.`}
            </p>
          </div>
          <div className="about-gives">
            <h3>Unlocks</h3>
            <ul key={step.name} className="gives">
              {step.gives.map((name) => {
                const picture = PICTURES[name];
                const { wide, high } = picture ?? { wide: 13, high: 13 };
                // Builds at two dots to a pixel, and the smaller pictures at three, all in the same room.
                const tall = high * (wide === 46 ? 2 : 3);
                return (
                  <li key={name} className={picture ? undefined : "undrawn"}>
                    <img
                      src={picture ? `/art/things/${picture.file}.png` : `/art/tree/${chapter.branches[step.branch].icon}.png`}
                      alt=""
                      width={wide}
                      height={high}
                      style={{ height: tall, marginBlock: (ROOM - tall) / 2 }}
                    />
                    {name}
                  </li>
                );
              })}
            </ul>
            {step.gives.some((name) => !PICTURES[name]) && <p className="about-links">Dark shapes don't have a picture yet.</p>}
          </div>
          <button type="button" className="shut" onClick={() => { back(); setPicked(""); }}>
            Close
          </button>
        </aside>
      )}
    </div>
  );
});

// A chapter's finish, to carry on a sentence with.
const start = (last: string) => last[0].toLowerCase() + last.slice(1);

export function ResearchTree() {
  // The chapter that's open. -1 is none.
  const [at, setAt] = useState(0);
  const [picked, setPicked] = useState("");
  const [isEvery, setIsEvery] = useState(false);
  const heads = useRef<(HTMLHeadingElement | null)[]>([]);

  const open = (n: number) => {
    setAt(n);
    setPicked("");
  };

  // Keep the name that was clicked where it is on the screen while a chapter above it closes, unless they scroll.
  const hold = (head: HTMLElement) => {
    const { top } = head.getBoundingClientRect();
    const end = performance.now() + GROW + 100;
    const over = new AbortController();
    for (const kind of ["wheel", "touchstart", "pointerdown", "keydown"]) addEventListener(kind, () => over.abort(), { signal: over.signal, passive: true });
    const still = () => {
      if (over.signal.aborted) return;
      scrollBy({ top: head.getBoundingClientRect().top - top, behavior: "instant" });
      if (performance.now() < end) requestAnimationFrame(still);
      else over.abort();
    };
    requestAnimationFrame(still);
  };

  // The address remembers the chapter.
  useEffect(() => {
    const read = () => {
      // Anything else, like #main, is a place on the page.
      const n = /^#\d+$/.test(location.hash) ? Number(location.hash.slice(1)) - 1 : -1;
      if (CHAPTERS[n]) open(n);
    };
    read();
    addEventListener("hashchange", read);
    return () => removeEventListener("hashchange", read);
  }, []);

  // A click anywhere but a step or the panel about it closes the panel, and so does Escape.
  useEffect(() => {
    const away = (event: Event) => {
      const isKey = event instanceof KeyboardEvent;
      if (isKey ? event.key !== "Escape" : (event.target as Element).closest(".about, .step")) return;
      if (isKey) back();
      setPicked("");
    };
    addEventListener("click", away);
    addEventListener("keydown", away);
    return () => {
      removeEventListener("click", away);
      removeEventListener("keydown", away);
    };
  }, []);

  return (
    <>
      <div className="page-top research-top">
        <h1>Research</h1>
        <p>
          Nine chapters, from a stall by the road to a cannery that feeds the whole state. Each has its own tree, and everyone at the stop works on it
          together. Start wherever you like, but the branches need each other: you can't finish one without help from the rest.
        </p>
        <p>
          Pick a step to see what it unlocks and what it takes to get there. It's still a plan, so any of it can change, and for now the game has
          chapters of its own and asks for different things on some steps. Spoilers ahead: this shows things the game hasn't told you yet.
        </p>
      </div>

      <div className="research" style={{ "--grow": `${GROW}ms` } as CSSProperties}>
        {CHAPTERS.map((chapter, n) => {
          const isOpen = n === at;
          const all = TREES[n];
          return (
            <section key={chapter.name} className={isOpen ? "chapter open" : "chapter"} aria-labelledby={`chapter-${n + 1}`}>
              <h2 id={`chapter-${n + 1}`} ref={(head) => void (heads.current[n] = head)}>
                <button
                  type="button"
                  aria-expanded={isOpen}
                  onClick={() => {
                    history.replaceState(null, "", isOpen ? location.pathname : `#${n + 1}`);
                    if (!isOpen) hold(heads.current[n]!);
                    open(isOpen ? -1 : n);
                  }}
                >
                  {n + 1}. {chapter.name}
                </button>
              </h2>
              <p>
                Trades: {chapter.trades}. {chapter.place}
              </p>
              <p>Buildings: {chapter.walls[0]} and {chapter.walls[1]}{n > 0 && ", each with its own roofs"}.</p>
              {n > 0 && (
                <p className="opens">
                  To open it: do three steps in every branch of {CHAPTERS[n - 1].name}, then {start(CHAPTERS[n - 1].last)}.
                </p>
              )}
              {n === CHAPTERS.length - 1 && <p className="opens">To finish it: do three steps in every branch, then {start(chapter.last)}.</p>}
              <div className="chapter-branches" aria-hidden="true">
                {chapter.branches.map((branch) => (
                  <img key={branch.name} src={`/art/tree/${branch.icon}.png`} alt="" width={13} height={13} />
                ))}
              </div>
              <div className="progress" aria-hidden="true">
                {STATES.flatMap(([state]) => Array.from({ length: count(all, state) }, (_, one) => <i key={`${state} ${one}`} className={`is-${state}`} />))}
              </div>
              <div className="chapter-grow" inert={!isOpen}>
                <Tree at={n} picked={isOpen ? picked : ""} setPicked={setPicked} isEvery={isEvery} setIsEvery={setIsEvery} />
              </div>
            </section>
          );
        })}
      </div>
    </>
  );
}
