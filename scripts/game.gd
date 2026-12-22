extends Control

const Mission := preload("res://scripts/mission.gd")
const Sound := preload("res://scripts/sound.gd")
const Field := preload("res://scripts/field.gd")
const Backdrop := preload("res://scripts/backdrop.gd")
const TITLE := preload("res://art/BarlowCondensed-ExtraBoldItalic.ttf")
const BOLD := preload("res://art/BarlowCondensed-Bold.ttf")
const BODY := preload("res://art/Barlow-SemiBold.ttf")
const WHITE := Color("eff6f3")
const GRAY := Color("a0b1bb")
const INK := Color("090f15")
const LIME := Color("caff51")
const GOLD := Field.GOLD
const RED := Field.RED
const PANEL := Color("0b131bed")
const CENTER := Vector2(720, 405)
const DEPLOY := Rect2(76, 421, 274, 65)
const HELP := Rect2(366, 421, 166, 65)
const AUDIO := Rect2(976, 14, 120, 49)
const SCREEN := Rect2(1100, 14, 156, 49)
const QUIT := Rect2(1272, 14, 94, 49)
const PRIMARY := Rect2(493, 457, 454, 60)
const SECONDARY := Rect2(493, 529, 454, 54)
const BACK := Rect2(493, 622, 454, 53)
const MAP_SCALE := 0.0625
# Best times from the smaller original layouts are not comparable with the current maps.
const RECORDS := "records_v2"

enum Mode { MENU, PLAY, PAUSE, WON, LOST, HELP }

var mode := Mode.MENU
var selected := 0
var hover := ""
var sound := Sound.new()
var backdrop := Backdrop.new()
var air := ShaderMaterial.new()
var m: Mission
var field: Field
var camera := Vector2.ZERO
var reduced_motion := false
var firing := false
var trigger_tap := false
var best := [0, 0, 0]
var config := ConfigFile.new()


func _ready() -> void:
	if FileAccess.file_exists("user://profile.cfg"):
		var err := config.load("user://profile.cfg")
		if err != OK:
			push_warning("Could not load profile: " + error_string(err))
	for i in 3:
		best[i] = config.get_value(RECORDS, Mission.NAMES[i], 0)
	sound.muted = config.get_value("audio", "muted", false)
	reduced_motion = config.get_value("display", "reduced_motion", DisplayServer.accessibility_should_reduce_animation() == 1)
	add_child(sound)
	backdrop.show_behind_parent = true
	add_child(backdrop)
	var film := ColorRect.new()
	film.name = "Atmosphere"
	film.show_behind_parent = true
	film.size = CENTER * 2
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.shader = preload("res://art/air.gdshader")
	film.material = air
	add_child(film)
	_set_mode(Mode.MENU)


func _save() -> void:
	config.set_value("audio", "muted", sound.muted)
	config.set_value("display", "reduced_motion", reduced_motion)
	for i in 3:
		config.set_value(RECORDS, Mission.NAMES[i], best[i])
	var err := config.save("user://profile.cfg")
	if err != OK:
		push_warning("Could not save profile: " + error_string(err))


func _set_mode(next: Mode) -> void:
	mode = next
	firing = false
	trigger_tap = false
	backdrop.visible = mode in [Mode.MENU, Mode.HELP]
	air.set_shader_parameter("rain", backdrop.visible)
	air.set_shader_parameter("damage", 0.0)
	air.set_shader_parameter("alarm", 0.0)
	sound.stop_radio()
	sound.set_lockdown(mode == Mode.PLAY and m.lockdown)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if mode == Mode.PLAY else Input.MOUSE_MODE_VISIBLE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hover = ""
	if field and backdrop.visible:
		field.queue_free()
		field = null
		m = null
	queue_redraw()


func _select(index: int) -> void:
	selected = posmod(index, 3)
	backdrop.index = selected
	backdrop.queue_redraw()
	queue_redraw()


func _start() -> void:
	if field:
		field.queue_free()
	m = Mission.new(selected, sound)
	field = Field.new(m)
	field.reduced_motion = reduced_motion
	field.show_behind_parent = true
	add_child(field)
	move_child(field, get_node("Atmosphere").get_index())
	camera = _camera_target()
	field.position = CENTER - camera
	_set_mode(Mode.PLAY)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAY:
		_set_mode(Mode.PAUSE)


func _fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				_fullscreen()
			KEY_F8:
				reduced_motion = not reduced_motion
				if field:
					field.reduced_motion = reduced_motion
					field.queue_redraw()
				_save()
				queue_redraw()
			KEY_M:
				_action("audio")
			KEY_ESCAPE:
				if mode == Mode.PLAY:
					_set_mode(Mode.PAUSE)
				elif mode == Mode.PAUSE:
					_set_mode(Mode.PLAY)
				else:
					_set_mode(Mode.MENU)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if mode != Mode.PLAY:
					_action("primary")
			KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
				if mode == Mode.MENU:
					_select(selected + (-1 if event.keycode in [KEY_LEFT, KEY_A] else 1))
					sound.play("click")
			KEY_1, KEY_2, KEY_3:
				if mode == Mode.MENU:
					_select(event.keycode - KEY_1)
			KEY_R:
				if mode == Mode.PLAY:
					m.reload()
			KEY_F1:
				if mode in [Mode.MENU, Mode.HELP]:
					_action("controls" if mode == Mode.MENU else "back")
	if mode == Mode.PLAY:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			firing = event.pressed
			trigger_tap = trigger_tap or firing
		return
	if event is InputEventMouseMotion:
		var item := _button_at(event.position)
		if hover != item:
			hover = item
			if not hover.is_empty():
				sound.play("hover")
			Input.set_default_cursor_shape(Input.CURSOR_ARROW if hover.is_empty() else Input.CURSOR_POINTING_HAND)
			queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_action(_button_at(event.position))


func _button_at(p: Vector2) -> String:
	if mode == Mode.MENU:
		for i in 3:
			if Backdrop.card(i).has_point(p):
				return str(i)
		if DEPLOY.has_point(p):
			return "primary"
		if HELP.has_point(p):
			return "controls"
		if AUDIO.has_point(p):
			return "audio"
		if SCREEN.has_point(p):
			return "screen"
		if QUIT.has_point(p):
			return "quit"
	elif mode == Mode.HELP:
		if BACK.has_point(p):
			return "back"
	else:
		if PRIMARY.has_point(p):
			return "primary"
		if SECONDARY.has_point(p):
			return "back"
	return ""


func _action(key: String) -> void:
	if key.is_empty():
		return
	sound.play("click")
	match key:
		"primary":
			match mode:
				Mode.HELP: _set_mode(Mode.MENU)
				Mode.PAUSE: _set_mode(Mode.PLAY)
				Mode.WON:
					_select(selected + 1)
					_start()
				_: _start()
		"controls": _set_mode(Mode.HELP)
		"back": _set_mode(Mode.MENU)
		"quit": get_tree().quit()
		"screen": _fullscreen()
		"audio":
			sound.muted = not sound.muted
			_save()
			queue_redraw()
		"0", "1", "2": _select(key.to_int())


func _camera_target() -> Vector2:
	var look := (get_local_mouse_position() - CENTER).limit_length(510) * 0.24
	return (m.player + look).clamp(CENTER - Vector2(128, 162), Mission.SIZE - CENTER + Vector2(128, 100))


func _physics_process(dt: float) -> void:
	if mode != Mode.PLAY:
		return
	var motion := Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	camera = camera.lerp(_camera_target(), 1.0 - exp(-dt * 10))
	var base := (CENTER - camera).round()
	var aim := get_local_mouse_position() - base - m.player
	m.step(dt, motion, aim, Input.is_key_pressed(KEY_SHIFT),
			firing or trigger_tap, Input.is_physical_key_pressed(KEY_E))
	trigger_tap = false
	field.position = base + field.shake().round()
	air.set_shader_parameter("damage", m.hurt / 0.44)
	air.set_shader_parameter("alarm", field.alarm_light())
	field.queue_redraw()
	queue_redraw()
	if m.hp <= 0:
		sound.play("loss")
		_set_mode(Mode.LOST)
	elif m.escaped:
		var seconds := ceili(m.elapsed)
		if not best[selected] or seconds < best[selected]:
			best[selected] = seconds
			_save()
		sound.play("win")
		_set_mode(Mode.WON)


func _draw() -> void:
	if mode == Mode.MENU:
		_menu()
	elif mode == Mode.PLAY:
		_hud()
	else:
		_overlay()


func _text(value: String, x: float, y: float, px: int, col := WHITE, font: Font = BODY,
		width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, Vector2(x, y), value, align, width, px, col)


func _center(value: String, y: float, px: int, col := WHITE, font: Font = BODY) -> void:
	_text(value, 0, y, px, col, font, 1440, HORIZONTAL_ALIGNMENT_CENTER)


func _button(box: Rect2, key: String, text: String, primary := false) -> void:
	var hot := hover == key
	var bg := (WHITE if hot else LIME) if primary else (Color("26373f") if hot else Color("101a23dd"))
	var fg := INK if primary else WHITE
	draw_rect(box, bg)
	if not primary:
		draw_rect(box, WHITE if hot else Color("475660"), false, 1.5)
	_text(text, box.position.x, box.get_center().y + 8, 25 if primary else 21, fg, BOLD, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _menu() -> void:
	draw_rect(Rect2(0, 0, 1440, 76), Color("080e14ed"))
	draw_line(Vector2(0, 76), Vector2(1440, 76), Color("273741"))
	for i in 3:
		var p := Vector2(78 + 12 * i, 51 + (4 if i == 1 else 0))
		draw_line(p, p + (Vector2(15, -35) if i == 1 else Vector2(11, -26)), LIME, 7)
	_text("HUSHLINE", 130, 51, 39, WHITE, TITLE)
	draw_line(Vector2(288, 25), Vector2(288, 53), Color("405058"), 2)
	_text("SOLO OPERATIONS", 310, 45, 17, GRAY)
	var ac := LIME if hover == "audio" else WHITE
	draw_colored_polygon(PackedVector2Array([Vector2(988, 35), Vector2(993, 35), Vector2(1000, 29),
		Vector2(1000, 48), Vector2(993, 42), Vector2(988, 42)]), ac)
	if not sound.muted:
		for r in [7, 11]:
			draw_arc(Vector2(999, 38), r, -0.75, 0.75, 8, ac, 1.6)
	_text("MUTED" if sound.muted else "AUDIO", 1020, 44, 16, ac)
	var sc := LIME if hover == "screen" else WHITE
	_corners(Rect2(1119, 30, 19, 16), sc, 6)
	_text("WINDOWED" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "FULLSCREEN", 1149, 44, 16, sc)
	draw_line(Vector2(1271, 26), Vector2(1271, 51), Color("405058"), 1)
	var qc := RED if hover == "quit" else WHITE
	draw_line(Vector2(1295, 32), Vector2(1308, 45), qc, 2)
	draw_line(Vector2(1308, 32), Vector2(1295, 45), qc, 2)
	_text("QUIT", 1319, 44, 16, qc)
	draw_rect(Rect2(78, 151, 38, 3), LIME)
	_text("MISSION   /   0%d" % (selected + 1), 130, 159, 20, LIME, BOLD)
	_text(Mission.NAMES[selected], 71, 268, 116, WHITE, TITLE)
	for i in 3:
		draw_rect(Rect2(79 + i * 9, 311 - i * 5, 6, 9 + i * 5), LIME if i <= selected else Color("42515a"))
	_text(["STANDARD", "VETERAN", "ELITE"][selected], 116, 319, 17, WHITE)
	draw_circle(Vector2(231, 313), 2, GRAY)
	_text("%02d GUARDS" % Mission.MAPS[selected].guards.size(), 253, 319, 17, GRAY)
	draw_circle(Vector2(367, 313), 2, GRAY)
	_text("BEST   " + (_clock(best[selected]) if best[selected] else "--:--"), 388, 319, 17, GRAY)
	_text(Mission.BRIEFS[selected], 77, 361, 21, Color("c2cdd1"))
	_text("Disable all three relays, then hold EXFIL for 5 seconds.", 77, 391, 21)
	_button(DEPLOY, "primary", "DEPLOY", true)
	for x in [298, 307]:
		draw_polyline(PackedVector2Array([Vector2(x, 446), Vector2(x + 7, 454), Vector2(x, 462)]), INK, 3)
	_button(HELP, "controls", "CONTROLS")
	_text("SELECT MAP", 77, 579, 22, WHITE, BOLD)
	draw_line(Vector2(201, 572), Vector2(1192, 572), Color("354049"))
	_text("1   /   2   /   3     SWITCH", 1211, 578, 16, GRAY, BODY, 153, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		var r := Backdrop.card(i)
		var active := selected == i
		var col := LIME if active else (WHITE if hover == str(i) else Color("46515a"))
		if not active:
			draw_rect(r, Color(INK, 0.12 if hover == str(i) else 0.35))
		draw_rect(r, col, false, 3 if active else 1)
		var p := r.position
		draw_rect(Rect2(p + Vector2(17, 16), Vector2(39, 27)), LIME if active else PANEL)
		_text("0%d" % (i + 1), p.x + 27, p.y + 36, 19, INK if active else WHITE, BOLD)
		_text(Mission.NAMES[i], p.x + 19, p.y + 128, 36, WHITE, TITLE)
		if active:
			var t := r.end - Vector2(35, 33)
			draw_circle(t, 13, LIME)
			draw_polyline(PackedVector2Array([t + Vector2(-6, 0), t + Vector2(-2, 4), t + Vector2(6, -5)]), INK, 3)


func _corners(box: Rect2, color: Color, n: float) -> void:
	for x in [-1, 1]:
		for y in [-1, 1]:
			var p := box.get_center() + box.size * Vector2(x, y) / 2
			draw_polyline(PackedVector2Array([p - Vector2(x * n, 0), p, p - Vector2(0, y * n)]), color, 2)


func _clock(seconds: int) -> String:
	return "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, CENTER * 2), Color("05090fb8"))
	var help := mode == Mode.HELP
	var box := Rect2(452, 117, 536, 583) if help else Rect2(452, 182, 536, 447)
	draw_rect(box, Color("0c151efa"))
	draw_rect(box, Color("36474e"), false, 1)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 4)), RED if mode == Mode.LOST else LIME)
	if help:
		_center("FIELD MANUAL", 193, 52, WHITE, TITLE)
		var rows := [["Move  /  Sneak", "W A S D   /   Shift"], ["Aim  /  Fire", "Mouse   /   Left click"],
			["Reload", "R"], ["Disable relay", "Hold E"], ["Open  /  close door", "E"], ["Pause  /  Resume", "Esc"],
			["Toggle audio  /  Fullscreen", "M   /   F11"],
			["Reduced motion: " + ("ON" if reduced_motion else "OFF"), "F8"]]
		for i in rows.size():
			var y := 232 + i * 33
			_text(rows[i][0], 495, y, 19)
			_text(rows[i][1], 494, y, 19, LIME, BODY, 451, HORIZONTAL_ALIGNMENT_RIGHT)
			draw_line(Vector2(495, y + 12), Vector2(945, y + 12), Color("29353e"))
		_center("Running and gunfire alert guards. Aim to spot them.", 505, 18, GRAY)
		_center("Doors block sight, but guards nearby hear them move.", 528, 18, GRAY)
		_center("Red rings mark footsteps. Avoid red sight cones.", 551, 18, GRAY)
		_center("Green kits restore health. The last relay triggers", 574, 18, GRAY)
		_center("Lockdown. Stay in EXFIL for 5 seconds to escape.", 597, 18, GRAY)
		_button(BACK, "back", "BACK", true)
		return
	_center(Mission.NAMES[selected], 245, 22, GRAY, BOLD)
	var title := "PAUSED" if mode == Mode.PAUSE else ("EXTRACTED" if mode == Mode.WON else "SIGNAL LOST")
	_center(title, 325, 74, RED if mode == Mode.LOST else WHITE, TITLE)
	var seconds := ceili(m.elapsed) if mode == Mode.WON else int(m.elapsed)
	_center("%s     /     %d RELAYS     /     %d KILLS" % [_clock(seconds), 3 - m.relays.size(), m.kills], 376, 21)
	if mode == Mode.PAUSE:
		_center("R   Reload      M   Audio      F8   Reduced motion: " + ("ON" if reduced_motion else "OFF"), 418, 17, GRAY)
	elif mode == Mode.WON:
		_center("PERSONAL BEST    " + _clock(best[selected]), 418, 18, LIME)
	else:
		_center("Stay behind cover and approach guards from behind.", 418, 17, GRAY)
	_button(PRIMARY, "primary", "RESUME" if mode == Mode.PAUSE else ("NEXT MAP" if mode == Mode.WON else "RETRY"), true)
	_button(SECONDARY, "back", "MAP SELECT")


func _hud() -> void:
	var extracting := m.lockdown
	var accent := LIME if extracting else GOLD
	draw_rect(Rect2(27, 25, 288, 82), PANEL)
	draw_rect(Rect2(27, 25, 4, 82), accent)
	_text(Mission.NAMES[selected], 50, 55, 18, GRAY)
	_text(_clock(int(m.elapsed)), 245, 55, 18)
	if m.exfil_left < Mission.EXFIL_DURATION:
		_text("HOLD EXFIL", 49, 89, 28, WHITE, BOLD)
		_text("%.1f s" % (ceili(m.exfil_left * 10) / 10.0), 240, 89, 27, LIME, BOLD)
	elif extracting:
		_text("RETURN TO EXFIL", 49, 89, 28, WHITE, BOLD)
	else:
		_text("DISABLE RELAYS", 49, 89, 28, WHITE, BOLD)
		_text("%d / 3" % (3 - m.relays.size()), 247, 89, 27, GOLD, BOLD)
	var map := Rect2(Vector2(1403, 34) - Vector2(Mission.SIZE.x * MAP_SCALE, 0), Mission.SIZE * MAP_SCALE)
	draw_rect(map.grow(9), PANEL)
	draw_rect(map, Color("19252e"))
	for wall in m.walls:
		draw_rect(Rect2(map.position + wall.position * MAP_SCALE, wall.size * MAP_SCALE), Color("49606c"))
	for prop in m.props:
		draw_rect(Rect2(map.position + prop.position * MAP_SCALE, prop.size * MAP_SCALE), Color("34464f"))
	for door in m.doorways:
		var rect: Rect2 = door.rect
		draw_rect(Rect2(map.position + rect.position * MAP_SCALE, rect.size * MAP_SCALE).grow(0.6),
				Color(LIME, 0.45) if door.open else Color("ff9a3c"))
	if extracting:
		_lockdown_hud(map)
	for kit in m.kits:
		var pos := map.position + kit * MAP_SCALE
		draw_line(pos - Vector2(3, 0), pos + Vector2(3, 0), Color("5debbb"), 2)
		draw_line(pos - Vector2(0, 3), pos + Vector2(0, 3), Color("5debbb"), 2)
	draw_arc(map.position + m.start * MAP_SCALE, 6, 0, TAU, 20, LIME if extracting else GRAY, 2)
	for relay in m.relays:
		var p := map.position + relay * MAP_SCALE
		draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 6, p + Vector2.RIGHT * 6,
			p + Vector2.DOWN * 6, p + Vector2.LEFT * 6]), GOLD)
	for g in m.patrol.guards:
		if g.hp > 0 and m.can_see(g.pos):
			draw_circle(map.position + g.pos * MAP_SCALE, 3, RED)
	var hero := map.position + m.player * MAP_SCALE
	var dir := Vector2.from_angle(m.angle)
	draw_colored_polygon(PackedVector2Array([hero + dir * 9, hero + dir.rotated(2.37) * 7,
		hero + dir.rotated(-2.37) * 7]), LIME)
	draw_rect(Rect2(27, 704, 277, 81), PANEL)
	var health_col := RED if m.hp <= 30 else LIME
	draw_rect(Rect2(48, 732, 20, 6), health_col)
	draw_rect(Rect2(55, 725, 6, 20), health_col)
	_text("%03d" % m.hp, 80, 748, 35, WHITE, TITLE)
	_text("QUIET" if m.quiet else "OPERATOR", 157, 744, 17, LIME if m.quiet else GRAY, BODY, 123, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 10:
		var bar := Rect2(48 + 23.5 * i, 760, 20, 8)
		draw_rect(bar, Color("34434d"))
		bar.size.x *= clampf((m.hp - i * 10) / 10.0, 0, 1)
		draw_rect(bar, health_col)
	draw_rect(Rect2(1152, 704, 261, 81), PANEL)
	_text("RELOADING" if m.reload_time > 0 else "VX-24   /   AUTO", 1173, 744, 18, GRAY)
	_text("%02d" % m.ammo, 1329, 751, 48, GOLD if m.ammo <= 6 else WHITE, TITLE)
	for i in Mission.MAG:
		var filled := i < m.ammo if not m.reload_time else i < Mission.MAG * (1.0 - m.reload_time / Mission.RELOAD)
		draw_rect(Rect2(1174 + i * 9, 760, 6, 9), WHITE if filled else Color("35434e"))
	var screen_pos := field.position + m.player
	if m.active >= 0:
		var origin := screen_pos + Vector2(-111, 54)
		draw_rect(Rect2(origin, Vector2(222, 45)), PANEL)
		_text("HOLD  E   /   DISABLE", origin.x, origin.y + 30, 22, GOLD, BOLD, 222, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(origin + Vector2(0, 43), Vector2(222 * m.progress / Mission.LINK, 4)), GOLD)
	elif m.near_door >= 0:
		var door := m.doorways[m.near_door]
		var blocked: bool = door.open and m.doorway_blocked(door)
		var prompt := "DOORWAY BLOCKED" if blocked else ("E   /   CLOSE DOOR" if door.open else "E   /   OPEN DOOR")
		var origin := screen_pos + Vector2(-111, 54)
		draw_rect(Rect2(origin, Vector2(222, 45)), PANEL)
		_text(prompt, origin.x, origin.y + 30, 22, GRAY if blocked else LIME, BOLD, 222, HORIZONTAL_ALIGNMENT_CENTER)
	elif m.message_time > 0 and not (extracting and m.lockdown_time < 3.0):
		draw_rect(Rect2(560, 108, 320, 43), PANEL)
		_center(m.message, 138, 24, LIME, BOLD)
	if m.elapsed < 9 and m.active == -1 and not extracting:
		draw_rect(Rect2(366, 733, 708, 43), PANEL)
		_center("WASD   Move       SHIFT   Sneak       LMB   Fire       R   Reload       E   Relay / Door       ESC   Pause", 761, 17)
	if m.hurt > 0:
		draw_arc(screen_pos, 67, m.damage_angle - 0.48, m.damage_angle + 0.48, 20, Color(RED, m.hurt / 0.44), 6)
	var mouse := get_local_mouse_position()
	for i in 4:
		var v := Vector2.from_angle(i * PI / 2 + (PI / 4 if m.hit > 0 else 0))
		var a := mouse + v * (6 + m.fire_time * 39)
		draw_line(a, a + v * 9, INK, 4)
		draw_line(a, a + v * 9, RED if m.hit > 0 else WHITE, 2)
	draw_circle(mouse, 2, LIME)


func _lockdown_hud(map: Rect2) -> void:
	var warning := m.wave_in <= Mission.DOOR_WARNING and not m.armed_doors.is_empty()
	var announce := m.lockdown_time < 3.0 and m.exfil_left == Mission.EXFIL_DURATION
	var box := Rect2(533, 25, 374, 84) if announce or warning else Rect2(569, 25, 302, 49)
	draw_rect(box, Color("200c13f2"))
	_corners(box, RED, 11)
	for side in [-1, 1]:
		var x: float = box.get_center().x + side * (box.size.x / 2 - 41)
		for i in 3:
			var p := Vector2(x + (i - 1) * 9, 60)
			draw_line(p, p + Vector2(7, -20), RED, 5)
	_center("LOCKDOWN", 62, 34, RED, TITLE)
	if announce:
		_center("GET TO EXTRACTION", 93, 21, WHITE, BOLD)
	elif warning:
		_center("REINFORCEMENTS INBOUND", 93, 21, WHITE, BOLD)
	for door in m.doors:
		var point := map.position + door * MAP_SCALE
		var span := m.inward(door).orthogonal() * 5
		draw_line(point - span, point + span, RED, 4)
		if warning and door in m.armed_doors:
			var radius := 10.0 if reduced_motion else 8.0 + 4.0 * cos(m.wave_in * TAU)
			draw_arc(point, radius, 0, TAU, 24, RED, 2)
