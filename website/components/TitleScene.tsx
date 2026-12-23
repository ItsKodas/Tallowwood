"use client";

import { useEffect, useRef, useState } from "react";
import { Scene } from "@/lib/scene";

// The fewest small pixels there's ever room for, as in the game. On a phone the name's on two lines, so it takes fewer.
const ROWS = 240;
const COLUMNS = 366;
const PHONE = 200;
// The most rows there's sky for.
const SKY = 492;
const FRAME = 1000 / 30;

export function TitleScene() {
  const canvas = useRef<HTMLCanvasElement>(null);
  const [ready, setReady] = useState(false);
  const [going, setGoing] = useState(true);
  const goes = useRef(true);

  useEffect(() => {
    const on = canvas.current!;
    const box = on.parentElement!;
    const calm = matchMedia("(prefers-reduced-motion: reduce)");
    if (calm.matches) {
      goes.current = false;
      setGoing(false);
    }
    const scene = new Scene(on);
    let frame = 0;
    let last = 0;
    let isSeen = true;
    let isOver = false;

    const fit = () => {
      const sharp = devicePixelRatio || 1;
      const wide = box.clientWidth * sharp;
      const high = box.clientHeight * sharp;
      const each = Math.max(Math.floor(Math.min(high / ROWS, wide / (wide < high ? PHONE : COLUMNS))), Math.ceil(high / SKY));
      scene.size(Math.ceil(wide / each), Math.ceil(high / each));
      on.style.width = `${(on.width * each) / sharp}px`;
      on.style.height = `${(on.height * each) / sharp}px`;
      box.style.setProperty("--px", `${each / sharp}px`);
      scene.draw();
    };
    const tick = (now: number) => {
      frame = requestAnimationFrame(tick);
      if (now - last < FRAME - 2) return;
      const passed = (now - last) / 1000;
      last = now;
      if (!goes.current || !isSeen) return;
      scene.step(passed);
      scene.draw();
    };
    const watch = new IntersectionObserver(([one]) => (isSeen = one.isIntersecting));
    const sizes = new ResizeObserver(fit);

    scene
      .load()
      .then(() => {
        if (isOver) return;
        fit();
        sizes.observe(box);
        watch.observe(box);
        setReady(true);
        last = performance.now();
        frame = requestAnimationFrame(tick);
      })
      // The still picture stays.
      .catch((problem) => console.warn("The title scene didn't load.", problem));
    return () => {
      isOver = true;
      cancelAnimationFrame(frame);
      watch.disconnect();
      sizes.disconnect();
    };
  }, []);

  return (
    <>
      <canvas ref={canvas} className="scene" data-ready={ready} aria-hidden="true" />
      {ready && (
        <button
          type="button"
          className="hold"
          onClick={() => {
            goes.current = !going;
            setGoing(!going);
          }}
        >
          {going ? "Stop the traffic" : "Start the traffic"}
        </button>
      )}
    </>
  );
}
