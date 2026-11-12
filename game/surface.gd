class_name CubeSurface
extends RefCounted

const CORE := 32.0
const RADIUS := 5.0
const UP := [Vector3.UP, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN]
const RIGHT := [Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]
const BACK := [Vector3.BACK, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.FORWARD]
const NAMES := ["Rainport", "Torii Ward", "Frostline", "Foundry", "Canopy", "Star Array"]
const COLORS := ["41f4df", "ff795f", "ad9bff", "ffbf68", "b6ef99", "78bbff"]

static func core_point(p: Vector3) -> Vector3:
	return p.clamp(Vector3.ONE * -CORE, Vector3.ONE * CORE)

static func up_at(p: Vector3) -> Vector3:
	return (core_point(p) - p).normalized()

static func project(p: Vector3) -> Vector3:
	return core_point(p) - up_at(p) * RADIUS

static func point(face: int, x: float, z: float) -> Vector3:
	return RIGHT[face] * x + BACK[face] * z - UP[face] * (CORE + RADIUS)

static func district(p: Vector3) -> int:
	var normal := up_at(p)
	var best := 0
	for i in range(1, 6):
		if normal.dot(UP[i]) > normal.dot(UP[best]):
			best = i
	return best

static func frame(up: Vector3, forward: Vector3) -> Basis:
	var back := -forward.slide(up).normalized()
	return Basis(up.cross(back).normalized(), up, back)
