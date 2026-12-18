extends "res://pixels.gd"

const Vessel := preload("res://vessel.gd")
const Boat := preload("res://boat.gd")
const VIEW := Vector2(400, 250)
const FOCUS := Vector2(200, 133)
const EDGE := Vector2(Vessel.HALF_MAP) * Vessel.CELL

@onready var boat: Boat = $Boat
@onready var whale: Vessel = $Whale
var active: Vessel
var camera := Vector2.ZERO
var dragging := false
var grabbed := 0.0
var clock := 0.0
var waves: Array[Vector3] = []
var shoals: Array[Vector2] = []


func _ready() -> void:
	boat.configure(Vector2(-304, -208), 3, 5)
	whale.configure(Vector2(-480, -320), 13, 10)
	active = whale
	active.avoid_parked(boat.at)
	camera = _camera_target()
	var rng := RandomNumberGenerator.new()
	rng.seed = 825
	for i in 292:
		waves.append(Vector3(rng.randf_range(0, 424), rng.randf_range(0, 264), rng.randf_range(0, TAU)))
	for x in range(-8, 8):
		for y in range(-6, 6):
			var offset := Vector2(rng.randf_range(24, 168), rng.randf_range(24, 168))
			shoals.append(Vector2(x, y) * 192 + offset)
	_track(0)


func _select(target: Vessel) -> void:
	if active == target:
		return
	active.park()
	active.expanded = false
	dragging = false
	target.avoid_parked(active.at)
	active = target


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB:
				_select(boat if active == whale else whale)
			KEY_1:
				_select(boat)
			KEY_2:
				_select(whale)
			KEY_SPACE:
				if active.stopped:
					active._resume()
				else:
					active.park()
			KEY_B:
				boat.toggle_stack()
			KEY_E:
				active.expanded = not active.expanded
			KEY_R:
				active.expanded = false
				active._resume()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		dragging = true
		grabbed = 0.0


func _input(event: InputEvent) -> void:
	# Only a press on water starts a gesture. Keep tracking it across the HUD button.
	if not dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		dragging = false
		if grabbed < 2 and not active.expanded:
			var goal: Vector2 = camera + (event.position - FOCUS) / PROJECTION
			active._sail_to(Vector2i((goal / Vessel.CELL).round()), true)
	elif event is InputEventMouseMotion:
		grabbed += absf(event.relative.x)
		if grabbed >= 2:
			if not active.inspection:
				active.park()
				active.inspection = true
			active.heading += event.relative.x * 0.029


func _process(delta: float) -> void:
	var axis := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	advance(minf(delta, 0.05), axis)


func advance(dt: float, axis: Vector2) -> void:
	clock += dt
	boat.advance(dt, axis if active == boat else Vector2.ZERO)
	whale.advance(dt, axis if active == whale else Vector2.ZERO)
	_track(dt)
	queue_redraw()
	$HUD.queue_redraw()


func _camera_target() -> Vector2:
	var target := active.at
	if active == whale:
		# The tail projects farther from the pivot than the nose.
		target -= Vector2.from_angle(whale.angle) * 34
	return target.clamp(-EDGE + FOCUS / PROJECTION, EDGE - (VIEW - FOCUS) / PROJECTION)


func _track(dt: float) -> void:
	camera = camera.lerp(_camera_target(), 1.0 - exp(-7.0 * dt))
	boat.position = project(boat.at)
	whale.position = project(whale.at)
	boat.z_index = 2 if boat.at.y >= whale.at.y else 1
	whale.z_index = 3 - boat.z_index


func project(world: Vector2) -> Vector2:
	return (FOCUS + (world - camera) * PROJECTION).round()


func _reef(p: Vector2) -> void:
	for offset in [Vector2(-16, 1), Vector2(5, -5), Vector2(0, 5)]:
		var q: Vector2 = p + offset
		_box(q + Vector2(-3, 3), 21, 2, TEAL)
		_box(q, 15, 5, INK)
		_box(q + Vector2(2, -4), 11, 7, Color("35507d"))
		_box(q + Vector2(2, -5), 9, 3, Color("7197aa"))
	_box(p - Vector2(4, 21), 6, 20, INK)
	_box(p - Vector2(3, 20), 4, 16, CREAM)
	_box(p - Vector2(3, 15), 4, 5, Color("fa4939"))
	_box(p - Vector2(5, 23), 8, 4, SUN if sin(clock * 4) > 0 else Color("fa4939"))


func _shoal(p: Vector2, i: int) -> void:
	var phase := clock * 0.8 + i
	if i % 3 == 0:
		for j in 4:
			var fish := p + Vector2(14 * sin(phase) + j * 9, 4 * cos(phase + j) + j * 5)
			var side := signf(cos(phase))
			_box(fish, 8, 3, Color("116f98"))
			_box(fish + Vector2(3 - side * 6, -1), 2, 5, DEEP)
			_box(fish + Vector2(3 + side * 2, 0), 2, 1, TEAL)
		return
	var shoal := Color("0ba9b7") if i % 3 == 1 else Color("0c8ead")
	for j in range(-6, 7):
		var width := 44 - j * j
		_box(p + Vector2(-width + roundf(sin(j + i) * 5), j * 3), width * 2, 3, shoal)
	for j in 5:
		var q := p + Vector2(j * 9 - 18, 5 * sin(i + j * 2))
		_box(q, 5, 3, DEEP)
		_box(q + Vector2(2, -2), 2, 4, TEAL)
		if i % 3 == 1:
			_box(q + Vector2(4, -3), 2, 3, Color("ff9167"))


func _draw() -> void:
	_box(Vector2.ZERO, 400, 250, SEA)
	for i in shoals.size():
		var p := project(shoals[i])
		if Rect2(-60, -36, 520, 322).has_point(p):
			_shoal(p, i)
	var shift := camera * PROJECTION
	for wave in waves:
		var phase := clock * 2 + wave.z
		var x := fposmod(wave.x - shift.x + 2 * sin(phase), 424) - 12
		var y := fposmod(wave.y - shift.y + sin(phase), 264) - 6
		var p := Vector2(x, y)
		_box(p, 3 + int(wave.z), 1, DEEP if wave.z < 3 else Color("12b2be"))
		if sin(phase) > 0.7:
			_box(p + Vector2(4, -1), 4, 1, TEAL)
	for cell in Vessel.REEFS:
		var rock := project(Vector2(cell) * Vessel.CELL)
		if Rect2(-28, -28, 456, 306).has_point(rock):
			_reef(rock)
	for side in [-1, 1]:
		var edge := project((EDGE - Vector2.ONE * 14) * side)
		for i in range(24):
			var x := fposmod(i * 18 - shift.x, 432) - 12
			var y := fposmod(i * 12 - shift.y, 288) - 12
			_box(Vector2(x, edge.y), 10, 3, CREAM if i % 2 else SUN)
			_box(Vector2(edge.x, y), 4, 7, CREAM if i % 2 else SUN)
	if not active.stopped:
		for cell in active.route:
			var p := project(Vector2(cell) * Vessel.CELL)
			_box(p - Vector2(2, 0), 5, 1, CREAM)
			_box(p - Vector2(0, 2), 1, 5, CREAM)
