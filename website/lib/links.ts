import type { Placed } from "./research";

// A link between branches: out under the step it comes from, along that gap, then down beside the step that needs it.
export type Link = { from: string; to: string; gap: number; along: number; gutter: number; beside: number; goesRight: boolean };
// Where every link runs, and how many run side by side in each gap under a row and each gutter between branches.
export type Routes = { links: Link[]; gaps: number[]; gutters: number[] };

type Span = { from: string; place: number; low: number; high: number; lane: number };
type Line = { from: string; x1: number; y1: number; x2: number; y2: number };

// The fewest lanes that keep links in the same place apart.
function lanes(spans: Map<string, Span>, places: number): number[] {
  const count = Array<number>(places).fill(0);
  for (let place = 0; place < places; place++) {
    const ends: number[] = [];
    for (const span of [...spans.values()].filter((one) => one.place === place).sort((a, b) => a.low - b.low)) {
      const free = ends.findIndex((end) => end < span.low);
      span.lane = free < 0 ? ends.length : free;
      ends[span.lane] = span.high;
    }
    count[place] = ends.length;
  }
  return count;
}

const widen = (spans: Map<string, Span>, from: string, place: number, ...ends: number[]) => {
  const key = `${from}/${place}`;
  const span = spans.get(key) ?? { from, place, low: Infinity, high: -Infinity, lane: 0 };
  span.low = Math.min(span.low, ...ends);
  span.high = Math.max(span.high, ...ends);
  spans.set(key, span);
};

// How tangled it is: one for each crossing, and a lot for two links on top of each other.
function tangle(lines: Line[]): number {
  let total = 0;
  for (let i = 0; i < lines.length; i++)
    for (let j = i + 1; j < lines.length; j++) {
      const a = lines[i];
      const b = lines[j];
      if (a.from === b.from || a.x1 > b.x2 || b.x1 > a.x2 || a.y1 > b.y2 || b.y1 > a.y2) continue;
      total += (a.x1 === a.x2) === (b.x1 === b.x2) ? 1000 : 1;
    }
  return total;
}

export function route(all: Map<string, Placed>, branches: number): Routes & { tangle: number } {
  const steps = [...all.values()];
  const rows = Math.max(...steps.map((step) => step.row)) + 1;
  const along = new Map<string, Span>();
  const beside = new Map<string, Span>();
  const pairs = steps.flatMap((to) => {
    if (!to.needs) return [];
    const from = all.get(to.needs)!;
    const goesRight = to.branch > from.branch;
    const gutter = goesRight ? to.branch - 1 : to.branch;
    widen(along, from.name, from.row, from.branch, gutter + 0.5);
    widen(beside, from.name, gutter, from.row + 0.9, to.row + 0.5);
    return [{ from, to, goesRight, gutter }];
  });
  const gaps = lanes(along, rows);
  const gutters = lanes(beside, branches - 1);

  const lines = (): Line[] => {
    // Links from the right come in a bit higher, so two that arrive in one gutter never meet.
    const into = (to: Placed, goesRight: boolean) => to.row * 100 + (goesRight ? 50 : 44);
    const line = (from: string, x1: number, y1: number, x2: number, y2: number) => ({ from, x1: Math.min(x1, x2), y1: Math.min(y1, y2), x2: Math.max(x1, x2), y2: Math.max(y1, y2) });
    const y = (from: Placed) => from.row * 100 + 90 + along.get(`${from.name}/${from.row}`)!.lane;
    return [
      ...steps.filter((step) => step.after).map((step) => line(step.after!, step.branch * 100, step.row * 100 - 20, step.branch * 100, step.row * 100)),
      ...pairs.flatMap(({ from, to, goesRight, gutter }) => {
        const x = gutter * 100 + 50 + beside.get(`${from.name}/${gutter}`)!.lane;
        return [
          line(from.name, from.branch * 100, from.row * 100 + 80, from.branch * 100, y(from)),
          line(from.name, from.branch * 100, y(from), x, y(from)),
          line(from.name, x, y(from), x, into(to, goesRight)),
          line(from.name, x, into(to, goesRight), to.branch * 100, into(to, goesRight)),
        ];
      }),
    ];
  };

  // Swap lanes for as long as it untangles something.
  let least = tangle(lines());
  for (let better = true; better; ) {
    better = false;
    for (const [spans, counts] of [[along, gaps], [beside, gutters]] as const)
      counts.forEach((count, place) => {
        const here = [...spans.values()].filter((span) => span.place === place);
        const swap = (a: number, b: number) => here.forEach((span) => (span.lane = span.lane === a ? b : span.lane === b ? a : span.lane));
        for (let a = 0; a < count; a++)
          for (let b = a + 1; b < count; b++) {
            swap(a, b);
            const now = tangle(lines());
            if (now < least) {
              least = now;
              better = true;
            } else swap(a, b);
          }
      });
  }

  return {
    links: pairs.map(({ from, to, goesRight, gutter }) => ({
      from: from.name,
      to: to.name,
      gap: from.row,
      along: along.get(`${from.name}/${from.row}`)!.lane,
      gutter,
      beside: beside.get(`${from.name}/${gutter}`)!.lane,
      goesRight,
    })),
    gaps,
    gutters,
    tangle: least,
  };
}
