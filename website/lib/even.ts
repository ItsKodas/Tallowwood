// Keeps the site's pixels all one size. A screen at 125% or 150% has no exact 2 or 3 pixels, so this picks the nearest that is
// a whole number of the screen's own. It also says how big the title screen's pixels are, so its name and signs never change
// size once it starts moving. It runs before anything's drawn. Without it the sizes in globals.css are used.

// When the name goes on two lines. globals.css has the same rule.
export const NARROW = "(orientation: portrait), (max-width: 600px)";
// The fewest small pixels there's ever room for, as in the game. With the name on two lines it takes fewer across.
const ROWS = 240;
const COLUMNS = 366;
const NARROW_COLUMNS = 200;
// How wide the name itself is, on one line and on two.
const NAME = 317;
const NARROW_NAME = 188;
// The most rows there's sky for. Past that lib/scene.ts makes more.
const SKY = 492;

export const EVEN = `(function () {
  var root = document.documentElement;
  function even() {
    var sharp = window.devicePixelRatio || 1;
    var small = matchMedia("(max-width: 1000px)").matches;
    var whole = function (size) { return Math.max(1, Math.round(size * sharp)) / sharp + "px"; };
    var shot = Math.max(1, small ? Math.ceil(sharp - 0.05) : Math.floor(2 * sharp + 0.25)) / sharp;
    root.style.setProperty("--px", whole(small ? 2 : 3));
    root.style.setProperty("--dot", whole(2));
    root.style.setProperty("--shot", shot);
    // As tall as .title is in globals.css.
    var wide = root.clientWidth;
    var high = Math.min(Math.max(root.clientHeight, 600), Math.max(wide * 2.3, 1000)) * sharp;
    var narrow = matchMedia("${NARROW}").matches;
    var fits = Math.min(high / ${ROWS}, wide * sharp / (narrow ? ${NARROW_COLUMNS} : ${COLUMNS}));
    // Room for both lines of the name between the menu above and the trees below.
    if (narrow) fits = Math.min(fits, (high - 180 * sharp) / (78 + 130));
    // Bigger than that if the sky would run out, but never so big the name doesn't fit.
    var most = Math.floor(wide * sharp / (narrow ? ${NARROW_NAME} : ${NAME}));
    var each = Math.max(1, Math.floor(fits), Math.min(Math.ceil(high / ${SKY}), most));
    root.style.setProperty("--title-px", each / sharp + "px");
    root.style.setProperty("--title-dot", whole(each / sharp >= 3.5 ? 3 : 2));
    if (small) root.style.removeProperty("--wide");
    else root.style.setProperty("--wide", 640 * shot + "px");
  }
  even();
  addEventListener("resize", even);
  // Moving to a screen with another scale doesn't always count as a resize.
  (function follow() {
    matchMedia("(resolution: " + window.devicePixelRatio + "dppx)").addEventListener("change", function () {
      dispatchEvent(new Event("resize"));
      follow();
    }, { once: true });
  })();
})();`;
