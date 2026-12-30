extends RefCounted
class_name LoopBuilder
## Converts lat/lon OSM coordinates into local ENU meters and finds a drivable 1 / 2 / 3 mi closed loop.

const MILE_M := 1609.344

static func laps_for_distance(dist_miles: int) -> int:
	match dist_miles:
		1: return 3
		2: return 2
		3: return 1
		_: return 1

static func latlon_to_local(lat: float, lon: float, origin_lat: float, origin_lon: float) -> Vector2:
	var m_per_lat := 111320.0
	var m_per_lon := 111320.0 * cos(deg_to_rad(origin_lat))
	return Vector2((lon - origin_lon) * m_per_lon, -(lat - origin_lat) * m_per_lat)

static func sample_elevation(pos: Vector2, radius_m: float, grid: PackedFloat32Array, g: int = 8) -> float:
	if grid.size() < g * g:
		return 0.0
	var u := clampf((pos.x + radius_m) / (2.0 * radius_m), 0.0, 1.0) * float(g - 1)
	var v := clampf((-pos.y + radius_m) / (2.0 * radius_m), 0.0, 1.0) * float(g - 1)
	var i0 := int(floor(u))
	var j0 := int(floor(v))
	var i1 := mini(g - 1, i0 + 1)
	var j1 := mini(g - 1, j0 + 1)
	var fu := u - float(i0)
	var fv := v - float(j0)
	var e00 := grid[j0 * g + i0]
	var e10 := grid[j0 * g + i1]
	var e01 := grid[j1 * g + i0]
	var e11 := grid[j1 * g + i1]
	return lerpf(lerpf(e00, e10, fu), lerpf(e01, e11, fu), fv)

static func smooth_loop_elevations(points: PackedVector3Array, passes: int = 3) -> PackedVector3Array:
	var n := points.size()
	if n < 3:
		return points
	var res := points.duplicate()
	for _p in range(passes):
		var ys := PackedFloat32Array()
		ys.resize(n)
		for i in range(n):
			var prev_y := res[(i - 1 + n) % n].y
			var next_y := res[(i + 1) % n].y
			ys[i] = prev_y * 0.25 + res[i].y * 0.5 + next_y * 0.25
		for i in range(n):
			var pt := res[i]
			res[i] = Vector3(pt.x, ys[i], pt.z)
	return res

static func build_checkpoints(points: PackedVector3Array, count: int = 8) -> Array[Dictionary]:
	var cps: Array[Dictionary] = []
	var n := points.size()
	if n < 2:
		return cps
	var step := maxi(1, n / count)
	for c in range(count):
		var idx := (c * step) % n
		var a := points[idx]
		var b := points[(idx + 1) % n]
		cps.append({
			"idx": c,
			"pos": a,
			"heading": atan2(b.z - a.z, b.x - a.x),
		})
	return cps

static func route_code(area_label: String, dist_miles: int, seed_num: int, total_len: float) -> String:
	var raw := "%s:%d:%d:%d" % [area_label, dist_miles, seed_num, int(round(total_len))]
	var h := absi(raw.hash()) % 0xFFFF
	return "NK-%04X" % h
