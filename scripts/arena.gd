extends Node2D

const Mission := preload("res://scripts/mission.gd")
const LABEL := preload("res://art/BarlowCondensed-Bold.ttf")
const FLOORS := [Color("1d3039"), Color("332e30"), Color("28293e")]
const METALS := [Color("384f59"), Color("51474a"), Color("42425c")]
const INK := Color("0b141c")
const LIME := Color("caff51")
# Per-map floor paint, in pixels: horizontal lanes, vertical aisles and big sector numbers.
const LANES := [[80, 1100, 2320], [200, 840, 1600, 2200], [700, 1640, 2320]]
const AISLES := [[1300, 2580], [], [820, 1400, 2440, 3020]]
const SECTORS := [
	[Vector2(150, 1260), Vector2(2360, 1740), Vector2(3480, 1120)],
	[Vector2(250, 1320), Vector2(1880, 1330), Vector2(3200, 1900)],
	[Vector2(1580, 2240), Vector2(830, 1560), Vector2(2900, 1560)]
]

# The map art is static but Godot renders every command of a canvas item each frame,
# so the arena is split into layers drawn in order, and the heavy layers are further
# split into chunks the renderer can skip while they are off camera. Each element is
# drawn once, by the chunk that holds its centre.
enum Layer { BASE, FLOOR, PAINT, SHADOWS, BORDER, WALLS, PROPS, LIGHTS }
const CHUNK := Vector2(640, 480)
const CHUNKED := [Layer.FLOOR, Layer.WALLS, Layer.PROPS]
const EVERYWHERE := Rect2(-100000, -100000, 200000, 200000)

var m: Mission
var layer: Layer
var region: Rect2
var rng := RandomNumberGenerator.new()
var halo: GradientTexture2D
var tint: Color


static func make_halo() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0, 0.35, 1])
	texture.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.32), Color.TRANSPARENT])
	return texture


static func areas(part: Layer) -> Array[Rect2]:
	if part not in CHUNKED:
		return [EVERYWHERE]
	var result: Array[Rect2] = []
	var cols := ceili(Mission.SIZE.x / CHUNK.x)
	var rows := ceili(Mission.SIZE.y / CHUNK.y)
	for x in cols:
		for y in rows:
			var area := Rect2(Vector2(x, y) * CHUNK, CHUNK)
			# Outer chunks also own anything drawn beyond the map edge.
			if x == 0:
				area = area.grow_side(SIDE_LEFT, 1000)
			if y == 0:
				area = area.grow_side(SIDE_TOP, 1000)
			if x == cols - 1:
				area = area.grow_side(SIDE_RIGHT, 1000)
			if y == rows - 1:
				area = area.grow_side(SIDE_BOTTOM, 1000)
			result.append(area)
	return result


func _init(mission: Mission, glow_texture: GradientTexture2D, part: Layer, area: Rect2) -> void:
	m = mission
	halo = glow_texture
	layer = part
	region = area
	tint = Mission.COLORS[m.id]


func glow(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(halo, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, color)


func _draw() -> void:
	rng.seed = 788 + m.id
	var floor_color: Color = FLOORS[m.id]
	var size := Mission.SIZE
	match layer:
		Layer.BASE:
			draw_rect(Rect2(-1000, -1000, size.x + 2000, size.y + 2000), Color("070e15"))
			draw_rect(Rect2(Vector2.ZERO, size), floor_color.darkened(0.26))
		Layer.FLOOR:
			_floor(floor_color)
		Layer.PAINT:
			for room in m.rooms:
				_room_floor(room, floor_color)
			_markings()
			_fixtures(floor_color)
		Layer.SHADOWS:
			for wall in m.walls:
				draw_rect(wall.grow(6), Color("00000044"))
				draw_rect(Rect2(wall.position + Vector2(8, 14), wall.size), Color("05101674"))
			for prop in m.props:
				draw_rect(Rect2(prop.position + Vector2(5, 9), prop.size), Color("05101680"))
		Layer.BORDER:
			for i in 4:
				_cover(m.walls[i], i)
		Layer.WALLS:
			for i in range(4, m.walls.size()):
				if region.has_point(m.walls[i].get_center()):
					_cover(m.walls[i], i)
		Layer.PROPS:
			for i in m.props.size():
				if region.has_point(m.props[i].get_center()):
					rng.seed = 7919 * (m.id + 1) + i
					_prop(m.props[i], i)
		Layer.LIGHTS:
			for x in range(160, int(size.x), 320):
				for y in [39, size.y - 39]:
					var p := Vector2(x, y)
					draw_rect(Rect2(p - Vector2(23, 2), Vector2(46, 4)), tint)
					glow(p, 150, Color(tint, 0.38))


# Tiles, rivets and scuffs, seeded per tile so each chunk only generates its own share.
# Fine detail is batched into a few multiline commands.
func _floor(floor_color: Color) -> void:
	var size := Mission.SIZE
	var dots := PackedVector2Array()
	var scuffs := {}
	for x in int(size.x / 160):
		for y in int(size.y / 160):
			var tile := Rect2(x * 160, y * 160, 160, 160)
			if not region.has_point(tile.get_center()):
				continue
			rng.seed = 788 + m.id * 100000 + x * 100 + y
			draw_rect(tile.grow(-1), floor_color.darkened(rng.randf_range(0, 0.14)))
			for v in [Vector2(6, 6), Vector2(154, 154)]:
				dots.append_array([tile.position + v - Vector2(1.4, 0), tile.position + v + Vector2(1.4, 0)])
			for i in 11:
				var p := tile.position + Vector2(rng.randf(), rng.randf()) * 160
				var end := p + Vector2(rng.randf_range(-12, 12), rng.randf_range(-3, 3))
				var key := Vector2i(mini(i % 3, 1), roundi(rng.randf_range(1, 4)))
				if not scuffs.has(key):
					scuffs[key] = PackedVector2Array()
				scuffs[key].append_array([p, end])
	if not dots.is_empty():
		draw_multiline(dots, Color("050e1566"), 2.8)
	for key in scuffs:
		draw_multiline(scuffs[key], Color("99adac1a") if key.x == 0 else Color("03070b33"), key.y)


func _fixtures(floor_color: Color) -> void:
	var size := Mission.SIZE
	for i in 36:
		var p := Vector2(rng.randi_range(1, int(size.x / 80) - 2), rng.randi_range(1, int(size.y / 80) - 2)) * 80
		draw_rect(Rect2(p, Vector2(48, 28)), INK)
		for n in 7:
			draw_rect(Rect2(p + Vector2(3 + n * 6, 2), Vector2(3, 24)), floor_color.lightened(0.06))
	for i in m.relays.size():
		var p := m.relays[i]
		draw_circle(p, 77, Color(tint, 0.07))
		for j in 16:
			draw_arc(p, 72, j * PI / 8, j * PI / 8 + 0.25, 5, Color(tint, 0.5), 3)
		draw_string(LABEL, p + Vector2(81, 10), "R0%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(tint, 0.34))
	draw_circle(m.start, 84, Color(LIME, 0.06))
	for j in 4:
		draw_arc(m.start, 82, j * PI / 2 + 0.1, j * PI / 2 + 1.47, 20, Color(LIME, 0.46), 3)
	draw_string(LABEL, m.start + Vector2(-80, 54), "EXFIL", HORIZONTAL_ALIGNMENT_CENTER, 160, 23, Color(LIME, 0.65))


func _room_floor(room: Rect2, floor_color: Color) -> void:
	var base := floor_color.lerp(INK, 0.3)
	draw_rect(room, base)
	var seam := Color(floor_color.lightened(0.12), 0.3)
	for x in range(int(room.position.x) + 40, int(room.end.x), 40):
		draw_line(Vector2(x, room.position.y), Vector2(x, room.end.y), seam, 1)
	for y in range(int(room.position.y) + 40, int(room.end.y), 40):
		draw_line(Vector2(room.position.x, y), Vector2(room.end.x, y), seam, 1)
	draw_rect(room.grow(-44), Color(tint, 0.1), false, 2)


func _markings() -> void:
	var paint := Color(tint, 0.22)
	var size := Mission.SIZE
	if m.id != 1:
		for y in LANES[m.id]:
			draw_dashed_line(Vector2(40, y), Vector2(size.x - 40, y), paint, 3, 28)
	for x in AISLES[m.id]:
		draw_line(Vector2(x, 40), Vector2(x, size.y - 40), Color(tint, 0.13), 5)
	for i in 3:
		draw_string(LABEL, SECTORS[m.id][i], "0%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Color(tint, 0.13))
	if m.id == 0:
		for y in LANES[0]:
			for x in range(100, int(size.x) - 110, 160):
				draw_polyline(PackedVector2Array([Vector2(x, y - 36), Vector2(x + 15, y - 24), Vector2(x, y - 12)]), paint, 6)
	elif m.id == 1:
		for y in LANES[1]:
			for x in range(40, int(size.x) - 40, 40):
				draw_rect(Rect2(x, y - 52, 15, 104), Color("14111277"))
			for offset in [-32, 32]:
				draw_rect(Rect2(40, y + offset - 5, size.x - 80, 10), INK)
				draw_rect(Rect2(40, y + offset - 5, size.x - 80, 4), Color("756362"))
	else:
		for p in [Vector2(440, 1160), Vector2(1920, 1200), Vector2(3400, 1160)]:
			for radius in [185, 193, 268]:
				draw_arc(p, radius, 0, TAU, 96, paint, 4)
			for d in 48:
				var unit := Vector2.from_angle(d * TAU / 48)
				draw_line(p + unit * 205, p + unit * 225, paint, 8)


func _cover(box: Rect2, i: int) -> void:
	var metal: Color = METALS[m.id]
	if minf(box.size.x, box.size.y) <= 40:
		_partition(box, metal)
		return
	var cargo := m.id != 2 and i >= 4 and box.get_area() > 21000
	if cargo and i % 3 == 1:
		metal = Color("71423b") if m.id == 0 else Color("385158")
	var vertical := box.size.y > box.size.x
	var length := maxf(box.size.x, box.size.y)
	var width := minf(box.size.x, box.size.y)
	draw_rect(box, INK)
	draw_rect(Rect2(box.position, box.size - Vector2(0, 9)), metal.darkened(0.32))
	draw_rect(box.grow(-3), metal)
	draw_line(box.position, Vector2(box.end.x, box.position.y), metal.lightened(0.36), 3)
	draw_rect(Rect2(box.position.x, box.end.y - 10, box.size.x, 10), metal.darkened(0.62))
	draw_set_transform(box.get_center(), PI / 2 if vertical else 0)
	var top := Vector2(-length, -width) * 0.5
	var face := Rect2(top, Vector2(length, width)).grow(-12)
	draw_rect(face, metal.darkened(0.27))
	if cargo:
		for x in range(18, int(length - 16), 16):
			draw_rect(Rect2(top + Vector2(x, 15), Vector2(9, width - 30)), metal)
			draw_rect(Rect2(top + Vector2(x, 15), Vector2(2, width - 30)), metal.lightened(0.12))
		draw_rect(Rect2(top + Vector2(20, 20), Vector2(54, 24)), INK)
		draw_string(LABEL, top + Vector2(26, 38), "HL-%02d" % i, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("b6c2c2"))
	else:
		for x in range(16, int(length - 18), 72):
			draw_rect(Rect2(top + Vector2(x, 14), Vector2(minf(68, length - x - 14), width - 28)), metal)
			draw_circle(top + Vector2(x + 4, 18), 2, INK)
		if i >= 4 and width >= 80:
			draw_circle(Vector2.ZERO, 27, INK)
			draw_circle(Vector2.ZERO, 23, metal)
			for n in 8:
				var dir := Vector2.from_angle(n * TAU / 8)
				draw_line(dir * 6, dir.rotated(0.4) * 19, INK, 6)
			draw_circle(Vector2.ZERO, 6, INK)
	if i >= 4:
		for x in [11.0, length - 47.0]:
			for k in 4:
				var p := top + Vector2(x + k * 9, width - 12)
				draw_line(p, p + Vector2(5, 8), Color("d6ad56"), 4)
		var lamp := Vector2(0, -width / 2 + 3)
		draw_rect(Rect2(lamp - Vector2(17, 2), Vector2(34, 4)), tint)
		glow(lamp, 100, Color(tint, 0.29))
	draw_set_transform(Vector2.ZERO)


# One-cell interior walls: a plain panelled partition with a lit top edge.
func _partition(box: Rect2, metal: Color) -> void:
	var vertical := box.size.y > box.size.x
	draw_rect(box, INK)
	draw_rect(box.grow(-3), metal.darkened(0.2))
	draw_rect(Rect2(box.position + Vector2(3, 3), Vector2(box.size.x - 6, 5)), metal.lightened(0.3))
	draw_rect(Rect2(box.position.x + 3, box.end.y - 10, box.size.x - 6, 7), metal.darkened(0.6))
	if vertical:
		for y in range(int(box.position.y) + 40, int(box.end.y), 40):
			draw_line(Vector2(box.position.x + 5, y), Vector2(box.end.x - 5, y), INK, 2)
		if box.size.y >= 240:
			var lamp := Vector2(box.end.x - 3, box.get_center().y)
			draw_rect(Rect2(lamp - Vector2(2, 17), Vector2(4, 34)), tint)
			glow(lamp, 80, Color(tint, 0.22))
	else:
		for x in range(int(box.position.x) + 40, int(box.end.x), 40):
			draw_line(Vector2(x, box.position.y + 8), Vector2(x, box.end.y - 10), INK, 2)
		if box.size.x >= 240:
			var lamp := Vector2(box.get_center().x, box.position.y + 3)
			draw_rect(Rect2(lamp - Vector2(17, 2), Vector2(34, 4)), tint)
			glow(lamp, 80, Color(tint, 0.22))


# Furniture is drawn one 40-pixel unit at a time, themed per map: crates and drums on
# the dock, lockers and cable drums in the depot, server racks and consoles at the core.
func _prop(box: Rect2, i: int) -> void:
	draw_rect(box, INK)
	var single := box.size == Vector2(40, 40)
	var vertical := box.size.y > box.size.x
	for x in range(int(box.position.x), int(box.end.x), 40):
		for y in range(int(box.position.y), int(box.end.y), 40):
			var unit := Rect2(x, y, 40, 40).grow(-3)
			match m.id:
				0:
					if single and i % 3 == 0:
						_drum(unit.get_center(), Color("2c6f86"))
					else:
						_crate(unit, Color("7a5634").lerp(Color("9a7044"), rng.randf()))
				1:
					if single and i % 2 == 0:
						_drum(unit.get_center(), Color("7b4a2c"))
					else:
						_locker(unit, Color("5d6a4a") if i % 3 else Color("7b4a2c"), vertical)
				_:
					_rack(unit, single)
	draw_line(box.position + Vector2(2, 2), Vector2(box.end.x - 2, box.position.y + 2), Color(1, 1, 1, 0.16), 2)


func _crate(unit: Rect2, wood: Color) -> void:
	draw_rect(unit, wood.darkened(0.35))
	draw_rect(unit.grow(-2), wood)
	draw_rect(unit.grow(-6), wood.darkened(0.18), false, 2)
	draw_line(unit.position + Vector2(6, 6), unit.end - Vector2(6, 6), wood.darkened(0.32), 3)
	draw_rect(Rect2(unit.position.x, unit.end.y - 5, unit.size.x, 5), wood.darkened(0.5))


func _drum(center: Vector2, paint: Color) -> void:
	draw_circle(center + Vector2(2, 3), 17, Color("03060d99"))
	draw_circle(center, 17, INK)
	draw_circle(center, 15, paint)
	draw_arc(center, 10, 0, TAU, 24, paint.lightened(0.3), 2)
	draw_circle(center, 4, paint.darkened(0.45))


func _locker(unit: Rect2, paint: Color, vertical: bool) -> void:
	draw_rect(unit, paint.darkened(0.4))
	draw_rect(unit.grow(-2), paint)
	for k in 3:
		var y := unit.position.y + 8 + k * 5
		draw_line(Vector2(unit.position.x + 7, y), Vector2(unit.end.x - 7, y), paint.darkened(0.45), 2)
	var handle := Rect2(unit.end.x - 11, unit.get_center().y + 2, 4, 9)
	if vertical:
		handle = Rect2(unit.get_center().x - 4, unit.end.y - 11, 9, 4)
	draw_rect(handle, Color("d6ad56"))
	draw_rect(Rect2(unit.position.x, unit.end.y - 5, unit.size.x, 5), paint.darkened(0.55))


func _rack(unit: Rect2, console: bool) -> void:
	draw_rect(unit, Color("1a222c"))
	draw_rect(unit.grow(-2), Color("27323f"))
	if console:
		var screen := Rect2(unit.position + Vector2(6, 6), Vector2(unit.size.x - 12, 16))
		draw_rect(screen, Color(tint, 0.55))
		glow(screen.get_center(), 34, Color(tint, 0.22))
	else:
		for k in 4:
			var y := unit.position.y + 7 + k * 7
			draw_rect(Rect2(unit.position.x + 6, y, unit.size.x - 12, 4), Color("141b23"))
			draw_rect(Rect2(unit.position.x + 7 + rng.randi_range(0, 18), y + 1, 3, 2),
					LIME if rng.randf() < 0.3 else Color(tint, 0.85))
	draw_rect(Rect2(unit.position.x, unit.end.y - 5, unit.size.x, 5), Color("10161d"))
