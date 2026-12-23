import sizesFrom from "./scene-sizes.json";
import VERSION from "./scene-version.json";

// The game's title screen, put back together from its own pictures: the last sun on the Glass House Mountains, the pine
// plantations sliding by in front of them, and everyone driving home. It moves the way the game's does (view/title/ there),
// and each picture is drawn one for one, so its pixels are the game's.

type Box = [number, number, number, number];
type Spot = [number, number];
// Where it goes and how big it is, and where each part is on the sheet.
type Size = { at: Box; body: Spot; dark?: Box; dark_on?: Spot; light?: Box; light_on?: Spot };
const SIZES = sizesFrom as unknown as Record<string, Size>;

export const LAND = 72;
const ROAD_HIGH = 124;
const EACH_UNIT = 64 / 3;
const OUR_SPEED = 1.3;
const NEAR = 0;
const SPEEDS = [4.6, 2.9];
const STRIPS = [
  { name: "peaks", speed: 3, high: 73, up: 50 },
  { name: "far_pines", speed: 9, high: 44, up: 14 },
  { name: "pines", speed: 17, high: 53, up: 5 },
];
const CLOUD_SPEED = 1.2;
const SKIES = [
  { name: "sky", ground: 245 },
  { name: "sky_tall", ground: 420 },
];

const KINDS = ["car", "semi", "car", "ute", "car", "semi", "caravan", "ute"] as const;
type Kind = (typeof KINDS)[number];
const LENGTHS: Record<Kind, number> = { car: 1.9, ute: 2, caravan: 4, semi: 5 };
const LOOKS: Record<Kind, string[]> = {
  car: ["car_0", "car_1", "car_2", "car_3", "car_8", "car_9"],
  ute: ["ute_0", "ute_1", "ute_4", "ute_5"],
  caravan: ["caravan_1", "caravan_2"],
  semi: ["semi_0", "semi_1", "semi_2", "semi_4"],
};
const BEYOND = 8;
const CLOSEST = 1.4;
const TRAINS = { train_commuter: 6.4, train_freight: 3.3 };
const FREIGHT_EVERY = 3;
const BLEND = 0.028;

type Vehicle = { kind: Kind; look: string; at: number; speed: number };
const between = (low: number, high: number) => low + Math.random() * (high - low);
const pick = <T,>(from: readonly T[]) => from[Math.floor(Math.random() * from.length)];

export class Scene {
  private pictures = new Map<string, HTMLImageElement>();
  private road = document.createElement("canvas");
  private roadPen = this.road.getContext("2d", { willReadFrequently: true })!;
  private pen: CanvasRenderingContext2D;
  private colors = new Uint32Array(0);
  private lanes: Vehicle[][] = [[], []];
  private gaps = [0, 0];
  private train: { name: keyof typeof TRAINS; at: number; way: 1 | -1 } | null = null;
  private quiet = 5;
  private lastTrain: keyof typeof TRAINS | null = null;
  // Where the still picture that's there first has everything (art/pages.py).
  private time = 20;
  private wide = 0;
  private high = 0;

  constructor(private canvas: HTMLCanvasElement) {
    this.pen = canvas.getContext("2d", { alpha: false })!;
  }

  async load() {
    const names = ["colors", "sheet", "sky", "sky_tall", "ground", "middle", "front", ...STRIPS.map((strip) => strip.name)];
    await Promise.all(
      names.map(async (name) => {
        const picture = new Image();
        picture.src = `/art/${name}.webp?v=${VERSION}`;
        await picture.decode();
        this.pictures.set(name, picture);
      }),
    );
    this.readColors();
  }

  // How many small pixels across and down it is.
  size(wide: number, high: number) {
    if (wide === this.wide && high === this.high) return;
    const isFirst = this.wide === 0;
    this.wide = this.canvas.width = this.road.width = wide;
    this.high = this.canvas.height = high;
    this.road.height = ROAD_HIGH;
    // As if everyone had been driving for a while.
    if (isFirst) for (let i = 0; i < 900; i++) this.drive(0.1);
  }

  step(seconds: number) {
    seconds = Math.min(seconds, 0.25);
    this.time += seconds;
    this.drive(seconds);
    this.runTrains(seconds);
  }

  draw() {
    const { pen, wide, high } = this;
    const ground = high - LAND;
    const sky = SKIES.find((one) => one.ground >= ground) ?? SKIES[1];
    const skyPicture = this.pictures.get(sky.name)!;
    const spare = Math.max(skyPicture.width - wide, 1);
    // To the end of the clouds and back.
    const drifted = Math.floor(this.time * CLOUD_SPEED) % (spare * 2);
    const across = -(drifted < spare ? drifted : spare * 2 - drifted);
    const top = ground - sky.ground;
    pen.drawImage(skyPicture, across, top);
    // On a very tall, narrow screen there's more sky than picture, so the top of it's turned over to carry on.
    if (top > 0) {
      pen.save();
      pen.translate(0, top);
      pen.scale(1, -1);
      pen.drawImage(skyPicture, across, 0);
      pen.restore();
    }
    for (const strip of STRIPS) this.slide(pen, strip.name, ground - strip.high - strip.up, Math.floor(this.time * strip.speed));
    this.drawRoad();
    pen.drawImage(this.road, 0, high - ROAD_HIGH);
  }

  private get units() {
    return this.wide / EACH_UNIT;
  }

  private slide(pen: CanvasRenderingContext2D, name: string, down: number, gone: number) {
    const picture = this.pictures.get(name)!;
    for (let x = -(gone % picture.width); x < this.wide; x += picture.width) pen.drawImage(picture, x, down);
  }

  private drawRoad() {
    const pen = this.roadPen;
    const gone = Math.round(this.time * OUR_SPEED * EACH_UNIT);
    pen.clearRect(0, 0, this.wide, ROAD_HIGH);
    this.slide(pen, "ground", 0, gone);
    if (this.train) {
      const { name, at, way } = this.train;
      const front = Math.round(at * EACH_UNIT);
      const [, top, wide, high] = SIZES[name].at;
      // Its picture faces left. Going right, it's the same thing in a mirror.
      if (way === 1) this.paste(SIZES[name].body, wide, high, this.wide - front, top);
      else {
        pen.save();
        pen.scale(-1, 1);
        this.paste(SIZES[name].body, wide, high, -front, top);
        pen.restore();
      }
    }
    this.slide(pen, "middle", 0, gone);
    for (const lane of [1, 0]) this.drawShade(lane);
    for (const lane of [1, 0]) this.drawVehicles(lane);
    this.slide(pen, "front", 0, gone);
    this.finish(gone);
  }

  // A piece of the sheet, onto the road.
  private paste(from: Spot, wide: number, high: number, x: number, y: number) {
    this.roadPen.drawImage(this.pictures.get("sheet")!, from[0], from[1], wide, high, x, y, wide, high);
  }

  private corner(vehicle: Vehicle, lane: number) {
    const middle = lane === NEAR ? this.wide - vehicle.at * EACH_UNIT : vehicle.at * EACH_UNIT;
    return Math.round(middle - SIZES[this.named(vehicle, lane)].at[2] / 2);
  }

  private named(vehicle: Vehicle, lane: number) {
    return `${vehicle.look}_${lane === NEAR ? "near" : "far"}`;
  }

  private drawShade(lane: number) {
    const pen = this.roadPen;
    for (const vehicle of this.lanes[lane]) {
      const name = this.named(vehicle, lane);
      const { dark, dark_on, light, light_on } = SIZES[name];
      const x = this.corner(vehicle, lane);
      if (dark && dark_on) {
        pen.globalCompositeOperation = "multiply";
        this.paste(dark_on, dark[2], dark[3], x + dark[0], dark[1]);
      }
      if (light && light_on) {
        pen.globalCompositeOperation = "lighter";
        this.paste(light_on, light[2], light[3], x + light[0], light[1]);
      }
    }
    pen.globalCompositeOperation = "source-over";
  }

  private drawVehicles(lane: number) {
    for (const vehicle of this.lanes[lane]) {
      const name = this.named(vehicle, lane);
      const { at, body } = SIZES[name];
      const [, top, wide, high] = at;
      const rolled = vehicle.at + (lane === NEAR ? -1 : 1) * this.time * OUR_SPEED;
      const frame = ((Math.floor(rolled * 5) % 4) + 4) % 4;
      this.paste([body[0] + frame * wide, body[1]], wide, high, this.corner(vehicle, lane), top);
    }
  }

  // Puts it in the game's few colors, with a checkered pattern between two of them that sticks to the ground.
  private finish(gone: number) {
    const picture = this.roadPen.getImageData(0, 0, this.wide, ROAD_HIGH);
    const from = picture.data;
    const to = new Uint32Array(from.buffer);
    const { wide, colors } = this;
    for (let y = 0, i = 0; y < ROAD_HIGH; y++) {
      for (let x = 0; x < wide; x++, i++) {
        const byte = i * 4;
        if (from[byte + 3] < 128) {
          to[i] = 0;
          continue;
        }
        const add = CHECKER[(((y & 3) << 2) | ((x + gone) & 3)) as number];
        const r = slot(from[byte] + add);
        const g = slot(from[byte + 1] + add);
        const b = slot(from[byte + 2] + add);
        to[i] = colors[(g << 8) | (b << 4) | r];
      }
    }
    this.roadPen.putImageData(picture, 0, 0);
  }

  private readColors() {
    const picture = this.pictures.get("colors")!;
    const canvas = document.createElement("canvas");
    canvas.width = picture.width;
    canvas.height = picture.height;
    const pen = canvas.getContext("2d")!;
    pen.drawImage(picture, 0, 0);
    this.colors = new Uint32Array(pen.getImageData(0, 0, canvas.width, canvas.height).data.buffer);
  }

  private back(vehicle: Vehicle) {
    return vehicle.at - LENGTHS[vehicle.kind] / 2;
  }

  // Nobody ever drives into anyone.
  private drive(seconds: number) {
    this.lanes.forEach((lane, i) => {
      lane.forEach((vehicle, place) => {
        const limit = place > 0 ? this.back(lane[place - 1]) - CLOSEST - LENGTHS[vehicle.kind] / 2 : Infinity;
        vehicle.at = Math.max(Math.min(vehicle.at + vehicle.speed * seconds, limit), vehicle.at);
      });
      while (lane.length > 0 && this.back(lane[0]) > this.units + BEYOND) lane.shift();
      const room = lane.length > 0 ? this.back(lane[lane.length - 1]) + BEYOND : Infinity;
      if (room > this.gaps[i]) {
        const kind = pick(KINDS);
        this.gaps[i] = between(2.5, 11);
        lane.push({ kind, look: pick(LOOKS[kind]), at: -BEYOND - LENGTHS[kind] / 2, speed: SPEEDS[i] * between(0.82, 1) });
      }
    });
  }

  private runTrains(seconds: number) {
    if (!this.train) {
      this.quiet -= seconds;
      if (this.quiet > 0) return;
      // A freight train only ever comes after a commuter one.
      const name = this.lastTrain === "train_commuter" && Math.random() < 1 / FREIGHT_EVERY ? "train_freight" : "train_commuter";
      this.lastTrain = name;
      this.train = { name, at: -1, way: Math.random() < 0.5 ? 1 : -1 };
    }
    this.train.at += TRAINS[this.train.name] * seconds;
    if (this.train.at - SIZES[this.train.name].at[2] / EACH_UNIT > this.units + 1) {
      this.train = null;
      this.quiet = between(14, 32);
    }
  }
}

const slot = (value: number) => (value <= 0 ? 0 : value >= 255 ? 15 : Math.floor((value * 16) / 255));

// A four by four checker, from darker to lighter.
const CHECKER = Array.from({ length: 16 }, (_, i) => {
  const x = i & 3;
  const y = i >> 2;
  const [ax, ay, bx, by] = [x & 1, y & 1, x >> 1, y >> 1];
  return (((ax * 2 + ay * 3 - ax * ay * 4) * 4 + bx * 2 + by * 3 - bx * by * 4 + 0.5) / 16 - 0.5) * BLEND * 255;
});
