class_name IsoUtil
extends RefCounted
## Shared isometric projection helpers for 32x16 tiles.
##
## A tile icon is 32x16 with its diamond top vertex at (16, 0). The tile for
## cell (x, y) is blitted at `tile_blit()`, so the diamond centre of a cell sits
## at `grid_to_world(x + 0.5, y + 0.5)`. Buildings are anchored on the bottom
## vertex of their footprint diamond, which is the projected grid vertex
## (gx + w, gy + h).

const TW := 32
const TH := 16
const HALF_W := 16.0
const HALF_H := 8.0

const X_OFFSET := 16.0


static func tile_blit(x: int, y: int) -> Vector2:
	return Vector2(float(x - y) * HALF_W, float(x + y) * HALF_H)


static func grid_to_world(gx: float, gy: float) -> Vector2:
	return Vector2((gx - gy) * HALF_W + X_OFFSET, (gx + gy) * HALF_H)


static func world_to_grid(pos: Vector2) -> Vector2:
	var a := (pos.x - X_OFFSET) / HALF_W
	var b := pos.y / HALF_H
	return Vector2((a + b) * 0.5, (b - a) * 0.5)


static func world_to_tile(pos: Vector2) -> Vector2i:
	var g := world_to_grid(pos)
	return Vector2i(int(floor(g.x)), int(floor(g.y)))


static func tile_center(x: int, y: int) -> Vector2:
	return grid_to_world(float(x) + 0.5, float(y) + 0.5)


static func footprint_vertex(gx: int, gy: int, w: int, h: int) -> Vector2:
	# Bottom vertex of the footprint diamond: the visual anchor for buildings.
	return grid_to_world(float(gx + w), float(gy + h))


static func facility_sprite_pos(gx: int, gy: int, w: int, h: int) -> Vector2:
	var anchor := Vector2(64, 92) if w >= 3 else Vector2(32, 60)
	return footprint_vertex(gx, gy, w, h) - anchor


static func diamond(x: int, y: int, grow: float = 0.0) -> PackedVector2Array:
	var c := tile_center(x, y)
	return PackedVector2Array([
		c + Vector2(0, -HALF_H - grow),
		c + Vector2(HALF_W + grow, 0),
		c + Vector2(0, HALF_H + grow),
		c + Vector2(-HALF_W - grow, 0),
		c + Vector2(0, -HALF_H - grow),
	])
