"use client";

import { useRef, useState } from "react";
import { TRAILER, shot } from "@/lib/site";

export function Trailer() {
  const film = useRef<HTMLVideoElement>(null);
  const [started, setStarted] = useState(false);
  return (
    <div className="film">
      <video
        ref={film}
        controls={started}
        tabIndex={started ? undefined : -1}
        playsInline
        preload="none"
        poster={shot("open")}
        width={1280}
        height={720}
        aria-label="The Tallowwood trailer, nearly a minute and a half of the game being played, with music and no talking"
        onPlay={() => setStarted(true)}
      >
        <source src={TRAILER} type="video/mp4" />
      </video>
      {!started && (
        <button
          type="button"
          className="sign"
          onClick={() => {
            setStarted(true);
            // The button's about to go, so whoever pressed it by keyboard carries on from the film.
            film.current?.focus();
            void film.current?.play();
          }}
        >
          <span>Trailer</span>
        </button>
      )}
    </div>
  );
}
