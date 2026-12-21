extends Node2D

const Mission := preload("res://scripts/mission.gd")
const LABEL := preload("res://art/BarlowCondensed-Bold.ttf")
const FLOORS := [Color("1d3039"), Color("332e30"), Color("28293e")]
const METALS := [Color("384f59"), Color("51474a"), Color("42425c")]
const INK := Color("0b141c")
const LIME := Color("caff51")

var m: Mission
var rng := RandomNumberGenerator.new()
var halo := GradientTexture2D.new()
var tint: Color


func _init(mission: Mission) -> void:
	m = mission
	tint = Mission.COLORS[m.id]
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(0.5, 0)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0, 0.35, 1])
	halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.32), Color.TRANSPARENT])


func glow(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(halo, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, color)


func _draw() -> void:
	rng.seed = 788 + m.id
	var floor_color: Color = FLOORS[m.id]
	draw_rect(Rect2(-1000, -1000, 4560, 3600), Color("070e15"))
	for x in 16:
		for y in 10:
			var tile := Rect2(x * 160, y * 160, 160, 160)
			draw_rect(tile, floor_color.darkened(0.26))
			draw_rect(tile.grow(-1), floor_color.darkened(rng.randf_range(0, 0.14)))
			for v in [Vector2(6, 6), Vector2(154, 154)]:
				draw_circle(tile.position + v, 1.4, Color("050e1566"))
	for i in 1750:
		var p := Vector2(rng.randf() * 2560, rng.randf() * 1600)
		draw_line(p, p + Vector2(rng.randf_range(-12, 12), rng.randf_range(-3, 3)),
				Color("99adac1a") if i % 3 == 0 else Color("03070b33"), rng.randf_range(1, 4))
	_markings()
	for i in 16:
		var p := Vector2(rng.randi_range(1, 30), rng.randi_range(1, 18)) * 80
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
	for wall in m.walls:
		draw_rect(wall.grow(6), Color("00000044"))
		draw_rect(Rect2(wall.position + Vector2(8, 14), wall.size), Color("05101674"))
	for i in m.walls.size():
		_cover(m.walls[i], i)
	for i in range(160, 2560, 320):
		for y in [39, 1561]:
			var p := Vector2(i, y)
			draw_rect(Rect2(p - Vector2(23, 2), Vector2(46, 4)), tint)
			glow(p, 150, Color(tint, 0.38))


func _markings() -> void:
	var paint := Color(tint, 0.22)
	for y in [320, 800, 1280]:
		draw_dashed_line(Vector2(40, y), Vector2(2520, y), paint, 3, 28)
	for x in [320, 1280, 2240]:
		draw_line(Vector2(x, 40), Vector2(x, 1560), Color(tint, 0.13), 5)
	for i in 3:
		draw_string(LABEL, Vector2(190 + 830 * i, 790), "0%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Color(tint, 0.13))
	if m.id == 0:
		for y in [160, 600, 1010, 1440]:
			for x in range(100, 2450, 160):
				draw_polyline(PackedVector2Array([Vector2(x, y), Vector2(x + 15, y + 12), Vector2(x, y + 24)]), paint, 6)
	elif m.id == 1:
		for y in [190, 565, 995, 1400]:
			for x in range(40, 2520, 40):
				draw_rect(Rect2(x, y - 52, 15, 104), Color("14111277"))
			for offset in [-32, 32]:
				draw_rect(Rect2(40, y + offset, 2480, 10), INK)
				draw_rect(Rect2(40, y + offset, 2480, 4), Color("756362"))
	else:
		for p in [Vector2(320, 800), Vector2(1280, 800), Vector2(2240, 800)]:
			for radius in [185, 193, 268]:
				draw_arc(p, radius, 0, TAU, 96, paint, 4)
			for d in 48:
				var unit := Vector2.from_angle(d * TAU / 48)
				draw_line(p + unit * 205, p + unit * 225, paint, 8)


func _cover(box: Rect2, i: int) -> void:
	var metal: Color = METALS[m.id]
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
