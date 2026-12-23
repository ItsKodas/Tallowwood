"use client";

import { useRef, useState } from "react";

export function Trailer() {
  const film = useRef<HTMLVideoElement>(null);
  const [started, setStarted] = useState(false);
  return (
    <div className="film">
      <video
        ref={film}
        controls={started}
        playsInline
        preload="none"
        poster="/shots/open.webp"
        width={1280}
        height={720}
        aria-label="The Tallowwood trailer, a minute and a half of the game being played, with music and no talking"
        onPlay={() => setStarted(true)}
      >
        <source src="/video/tallowwood-trailer.mp4" type="video/mp4" />
      </video>
      {!started && (
        <button
          type="button"
          className="sign"
          onClick={() => {
            setStarted(true);
            void film.current?.play();
          }}
        >
          <span>Trailer</span>
        </button>
      )}
    </div>
  );
}
