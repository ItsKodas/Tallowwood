class_name DinerSigns
extends RefCounted

# The little pictures over people and vehicles. They show what everyone can see: who still has to order, who's
# waiting, and how the food went down. Never what someone wants.

const WIDTH := 9
const SOON_SECONDS := 25.0
const INK := {"#": Color("2f2848"), "r": Color("c4432b"), "o": Color("ef8a2c"), "b": Color("2c4f96")}
const PICTURES := {
	"order": [
		"...###...", "..#...#..", "......#..", ".....#...", "....#....", "....#....", ".........", "....#....",
	],
	"wait": [
		".#.#..##.", ".#.#.###.", ".#.#.###.", ".###.###.", "..#...#..", "..#...#..", "..#...#..", "..#...#..",
	],
	"order_soon": [
		".rrr...r.", "r...r..r.", "....r..r.", "...r...r.", "..r....r.", "..r......", ".......r.", "..r....r.",
	],
	"wait_soon": [
		"r.r.rr.r.", "r.r.rr.r.", "r.r.rr.r.", "rrr.rr.r.", ".r..r..r.", ".r..r....", ".r..r..r.", ".r..r..r.",
	],
	"hit": [
		".rr...rr.", "rrrr.rrrr", "rrrrrrrrr", "rrrrrrrrr", ".rrrrrrr.", "..rrrrr..", "...rrr...", "....r....",
	],
	"miss": [
		".........", ".##...##.", ".##...##.", ".........", ".........", ".#######.", ".........", ".........",
	],
	"flawed": [
		".........", ".##...##.", ".##...##.", ".........", ".##...##.", "#..###..#", ".........", ".........",
	],
	"refused": [
		"rr.....rr", ".rr...rr.", "..rr.rr..", "...rrr...", "...rrr...", "..rr.rr..", ".rr...rr.", "rr.....rr",
	],
	"hungry": [
		".##...##.", ".##...##.", ".......b.", "..###..b.", ".#...#...", "#.....#..", ".........", ".........",
	],
	"park": [
		"..####...", "..#...#..", "..#...#..", "..####...", "..#......", "..#......", "..#......", "..#......",
	],
	"park_soon": [
		"rrrr...r.", "r...r..r.", "r...r..r.", "rrrr...r.", "r......r.", "r........", "r......r.", "r......r.",
	],
	"loose": [
		"..#####..", ".######..", ".######..", "...oo....", "...oo....", "...oo....", "...oo....", "...oo....",
	],
}


static func of(diner: Dictionary, view: Dictionary) -> String:
	if not StationWords.is_waiting(diner):
		return ""
	var picture := "wait" if StationWords.is_in(diner, view) else "order"
	return picture + ("_soon" if diner.patience < SOON_SECONDS else "")


static func of_vehicle(vehicle: Dictionary) -> String:
	if vehicle.square == 0:
		return "park_soon" if vehicle.seconds_left < SOON_SECONDS / 2.0 else "park"
	return "loose" if vehicle.loose else ""


# In a white bubble with a tail.
static func texture(picture: String) -> ImageTexture:
	var rows: Array = PICTURES[picture]
	var image := Image.create_empty(WIDTH + 4, rows.size() + 7, false, Image.FORMAT_RGBA8)
	var bubble := Rect2i(1, 1, WIDTH + 2, rows.size() + 2)
	image.fill_rect(bubble.grow_individual(1, 0, 1, 0), INK["#"])
	image.fill_rect(bubble.grow_individual(0, 1, 0, 1), INK["#"])
	image.fill_rect(bubble, Carry.CHINA)
	var tail := Vector2i(image.get_width() / 2, rows.size() + 3)
	for i in 3:
		image.fill_rect(Rect2i(tail.x - 2 + i, tail.y + i, 5 - i * 2, 1), INK["#"])
		image.fill_rect(Rect2i(tail.x - 1 + i, tail.y + i, maxi(3 - i * 2, 0), 1), Carry.CHINA)
	for y in rows.size():
		for x in WIDTH:
			if rows[y][x] != ".":
				image.set_pixel(x + 2, y + 2, INK[rows[y][x]])
	return ImageTexture.create_from_image(image)
