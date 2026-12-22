extends RefCounted

const CELL := 40.0
const RADIUS := 17.0
const HALF_CONE := 0.58
const SIGHT := 380.0
const LOCKDOWN_SIGHT := 500.0

var guards: Array[Dictionary] = []
var sight := SIGHT
var radio_call := ""
# Centres of doorways that guards slid open during the last step.
var opened: Array[Vector2] = []
var _doors: Array[Dictionary] = []
var _alarms: Dictionary[Vector2, float] = {}
var _grid := AStarGrid2D.new()
var _walls: Array[Rect2] = []
var _sight: Array[Rect2] = []
var _cover: Array[Rect2] = []
var _origin: Vector2


func setup(bounds: Rect2, walls: Array[Rect2], spawns: Array[Vector2], doors: Array[Dictionary] = []) -> void:
	guards.clear()
	_walls = walls.duplicate()
	_doors = doors
	_origin = bounds.position
	_grid.clear()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i(bounds.size / CELL))
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = _origin + _grid.cell_size * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	# Doorways stay walkable on the grid; guards slide closed doors open as they reach them.
	for wall in walls:
		_grid.fill_solid_region(Rect2i(_cell(wall.position), Vector2i(wall.size / CELL)))
	_rebuild()
	for pos in spawns:
		spawn(pos, randf_range(-PI, PI))


func set_door(door: Dictionary, open: bool) -> void:
	door.open = open
	_rebuild()


# Guards within earshot of a loud sound leave their beat to investigate it.
func alarm(origin: Vector2, radius: float) -> void:
	_alarms[origin] = radius


func _rebuild() -> void:
	_sight = _walls.duplicate()
	for door in _doors:
		if not door.open:
			_sight.append(door.rect)
	_cover.clear()
	for box in _sight:
		_cover.append(box.grow(RADIUS))


func spawn(pos: Vector2, angle: float, heavy := false, cooldown := 0.0) -> void:
	var health := 130.0 if heavy else 65.0
	guards.append({
		"pos": pos, "home": pos, "angle": angle, "heavy": heavy,
		"hp": health, "max_hp": health, "state": "patrol", "cooldown": cooldown, "aim": 0.0,
		"target": pos, "timer": 0.0, "repath": 0.0, "path": PackedVector2Array(),
		"footfall": pos, "step_age": 1.0
	})


func step(delta: float, player: Vector2, noise_radius: float, lockdown: bool) -> Array[Vector2]:
	var shots: Array[Vector2] = []
	radio_call = ""
	opened.clear()
	sight = LOCKDOWN_SIGHT if lockdown else SIGHT
	for g in guards:
		if g.hp <= 0.0:
			continue
		g.cooldown = maxf(0.0, g.cooldown - delta)
		g.repath -= delta
		g.timer -= delta
		var offset: Vector2 = player - g.pos
		var distance := offset.length()
		var visible := distance <= sight and (distance < 40 or absf(angle_difference(g.angle, offset.angle())) <= HALF_CONE) \
				and _clear(g.pos, player, _sight)
		if visible:
			if g.state != "alert":
				radio_call = "radio_contact"
				g.state = "alert"
				g.repath = 0.0
				g.aim = randf_range(0.32, 0.48)
			g.target = player
			g.angle = rotate_toward(g.angle, offset.angle(), delta * 5.0)
			if lockdown:
				g.aim = minf(g.aim, 0.2)
			g.aim -= delta
			if g.aim <= 0.0 and g.cooldown <= 0.0 and absf(angle_difference(g.angle, offset.angle())) < 0.15:
				shots.append(g.pos)
				g.cooldown = randf_range(0.65, 0.8)
			if distance <= 190.0:
				g.path.clear()
				g.repath = 0.0
		else:
			var noise := _alarm_near(g.pos)
			if lockdown or distance <= noise_radius:
				if g.state == "patrol" and distance <= noise_radius and radio_call.is_empty():
					radio_call = "radio_noise"
				_investigate(g, player)
			elif noise != Vector2.INF:
				if g.state == "patrol" and radio_call.is_empty():
					radio_call = "radio_noise"
				_investigate(g, noise)
			elif g.state == "alert":
				_investigate(g, g.target)
			if g.state == "search" and g.timer <= 0.0:
				g.state = "patrol"
				g.path.clear()
				g.repath = 0.0

		if g.repath <= 0.0:
			if g.state == "patrol" and g.path.is_empty():
				var goal: Vector2 = g.home + Vector2.from_angle(randf() * TAU) * randf_range(120.0, 360.0)
				_route(g, goal)
			elif g.state == "search" or (visible and distance > 190.0):
				_route(g, g.target)
		_move(g, delta * (1.45 if lockdown else 1.0))
		g.step_age += delta
		if g.footfall.distance_to(g.pos) >= 48:
			g.footfall = g.pos
			g.step_age = 0.0
	_alarms.clear()
	return shots


func _alarm_near(pos: Vector2) -> Vector2:
	for origin in _alarms:
		if pos.distance_to(origin) <= _alarms[origin]:
			return origin
	return Vector2.INF


func _investigate(g: Dictionary, target: Vector2) -> void:
	if g.state != "search":
		g.repath = 0.0
	g.state = "search"
	g.target = target
	g.timer = 6.0


func _cell(pos: Vector2) -> Vector2i:
	return Vector2i(((pos - _origin) / CELL).floor())


func _route(g: Dictionary, goal: Vector2) -> void:
	g.repath = randf_range(0.28, 0.45)
	var dest := _cell(goal)
	if _grid.is_in_boundsv(dest) and not _grid.is_point_solid(dest):
		g.path = _grid.get_point_path(_cell(g.pos), dest, true)


func _clear(start: Vector2, end: Vector2, obstacles: Array[Rect2]) -> bool:
	# Check the two box axes, then the segment normal to exclude near misses.
	var span := Rect2(start, end - start).abs()
	var normal := (end - start).orthogonal()
	for wall in obstacles:
		if not wall.intersects(span, true):
			continue
		if absf(normal.dot(wall.get_center() - start)) <= normal.abs().dot(wall.size) * 0.5:
			return false
	return true


func _open_ahead(pos: Vector2, waypoint: Vector2) -> void:
	for door in _doors:
		if not door.open and pos.distance_to(waypoint) < 70 and door.rect.grow(RADIUS + 4).has_point(waypoint):
			set_door(door, true)
			opened.append(door.rect.get_center())


func _move(g: Dictionary, delta: float) -> void:
	var path: PackedVector2Array = g.path
	while path.size() > 1 and _clear(g.pos, path[1], _cover):
		path.remove_at(0)
	if not path.is_empty() and g.pos.distance_to(path[0]) < 2.5:
		path.remove_at(0)
	g.path = path
	if not path.is_empty():
		_open_ahead(g.pos, path[0])
	var heading := Vector2.ZERO
	if not path.is_empty():
		heading = g.pos.direction_to(path[0])
	if g.state != "alert":
		if heading != Vector2.ZERO:
			g.angle = rotate_toward(g.angle, heading.angle(), delta * 3.8)
		else:
			g.angle += delta * 1.6

	var steering := heading
	for other in guards:
		if other.hp <= 0.0 or is_same(g, other):
			continue
		var apart: Vector2 = g.pos - other.pos
		if apart.length_squared() < 54.0 * 54.0:
			steering += apart.normalized() * (54.0 - apart.length()) / 20.0
	var speed := 75.0 if g.state == "patrol" else (110.0 if g.state == "search" else 130.0)
	if steering.is_zero_approx():
		return
	var travel := speed * delta
	if not path.is_empty():
		travel = minf(travel, g.pos.distance_to(path[0]))
	var next: Vector2 = g.pos + steering.limit_length() * travel
	if _clear(g.pos, next, _cover):
		g.pos = next
	elif not path.is_empty():
		var fallback: Vector2 = g.pos.move_toward(path[0], travel)
		if _clear(g.pos, fallback, _cover):
			g.pos = fallback
		else:
			g.path.clear()
