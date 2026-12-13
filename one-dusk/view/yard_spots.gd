class_name YardSpots
extends RefCounted

# Where vehicles and diners are drawn, in map cells. The rules only know squares and ids.

# The middle of the near lane, just past the edge of the map, so nobody walks into the queue.
const LANE_Y := 16.7
const QUEUE_FRONT_X := 13.0
const QUEUE_GAP := 0.5
const SEATS := Tuning.BENCH_SEATS
const NO_SEAT := Vector3i(-1, -1, -1)
const BESIDE_GAP := 0.4


# Waiting vehicles line up on the road, first come first.
static func vehicle_rect(vehicle: Dictionary, all: Array) -> Rect2:
	var size := Vector2(vehicle.squares, 1.0)
	if vehicle.square > 0:
		return Rect2(Layout.yard_cell(vehicle.square), size)
	var front := QUEUE_FRONT_X
	for other in all:
		if other.id == vehicle.id:
			break
		if other.square == 0:
			front -= other.squares + QUEUE_GAP
	return Rect2(Vector2(front - size.x, LANE_Y - size.y / 2.0), size)


# On the kitchen side, a step apart. Two to a vehicle at most, so even a ute has room.
static func beside(rect: Rect2, place: int) -> Vector2:
	return Vector2(rect.position.x + 0.25 + place * 0.5, rect.position.y - BESIDE_GAP)


# A seat is a bench's cell and which of its seats it is.
static func free_seat(benches: Array, taken: Array) -> Vector3i:
	for cell in benches:
		for i in SEATS:
			var seat := Vector3i(cell.x, cell.y, i)
			if not taken.has(seat):
				return seat
	return NO_SEAT


# Two on the far side of the table and one on the near side.
static func seat_spot(seat: Vector3i) -> Vector2:
	return Vector2(seat.x, seat.y) + [Vector2(0.25, 0.88), Vector2(0.75, 0.88), Vector2(0.5, 0.1)][seat.z]


static func seat_facing(seat: Vector3i) -> float:
	return PI / 2.0 if seat.z == 2 else -PI / 2.0
