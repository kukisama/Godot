extends SceneTree

const SCENE := preload("res://boat.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ocean := SCENE.instantiate()
	root.add_child(ocean)
	ocean.set_process(false)
	_test_helm(ocean)
	_test_stack_toggle(ocean)
	_test_edges(ocean)
	var boat = ocean.boat
	boat.at = Vector2(0, 5) * boat.CELL
	boat.park()
	boat._resume()
	var start: Vector2 = boat.at
	var original: Array = boat.route.duplicate()
	assert(not original.is_empty())
	boat._sail_to(Vector2i.ZERO, true)
	assert(boat.route == original)
	boat._sail_to(Vector2i(0, -5), true)
	for cell in boat.route:
		assert(not boat.grid.is_point_solid(cell))
	var max_lean := 0.0
	for i in 900:
		boat.advance(1.0 / 60.0)
		assert(boat.at.length() > 4 * boat.CELL)
		max_lean = maxf(max_lean, absf(boat.sway))
	assert(boat.at == -start and boat.stopped and boat.wake.is_empty())
	assert(max_lean > 0.1 and absf(boat.sway) < 0.01)
	boat.expanded = true
	boat.inspection = true
	boat.heading += PI / 2
	for i in 180:
		boat.advance(1.0 / 60.0)
	assert(boat.at == -start and absf(angle_difference(boat.angle, boat.heading)) < 0.01)
	for i in range(1, 6):
		assert(boat._anchor(0, 0, i).y < boat._anchor(0, 0, i - 1).y - 8)
	boat._resume()
	for i in 60:
		boat.advance(1.0 / 60.0)
	assert(boat.at != -start and not boat.stopped and not boat.inspection)
	print("BOAT_OK: detour, arrival, wake, sway, layer spacing, orbit, resume")
	quit()


func _test_helm(ocean) -> void:
	var start: Vector2 = ocean.whale.at
	var moored: Vector2 = ocean.boat.at
	var camera: Vector2 = ocean.camera
	var previous: float = ocean.whale.angle
	for i in 120:
		ocean.advance(1.0 / 60, Vector2(-1, -1))
		assert(absf(angle_difference(previous, ocean.whale.angle)) < 0.05)
		previous = ocean.whale.angle
	var distance: Vector2 = ocean.whale.at - start
	assert(distance.x < -60 and absf(distance.x - distance.y) < 0.01)
	assert(ocean.whale.speed <= ocean.whale.cruising_speed + 0.01)
	assert(ocean.boat.at == moored and ocean.camera.distance_to(camera) > 50)
	assert(absf(angle_difference(ocean.whale.angle, distance.angle())) < 0.01)
	var toggle := InputEventKey.new()
	toggle.keycode = KEY_TAB
	toggle.pressed = true
	ocean._unhandled_input(toggle)
	var anchored: Vector2 = ocean.whale.at
	assert(ocean.active == ocean.boat and ocean.whale.stopped)
	assert(ocean.boat.grid.is_point_solid(Vector2i((anchored / ocean.boat.CELL).round())))
	for i in 120:
		ocean.advance(1.0 / 60, Vector2.RIGHT)
	assert(ocean.whale.at == anchored and ocean.boat.at.x > moored.x + 50)
	assert(ocean.boat.at.y == moored.y)
	for i in 60:
		ocean.advance(1.0 / 60, Vector2.ZERO)
	assert(ocean.boat.stopped and ocean.boat.speed == 0)
	print("HELM_OK: diagonal, smooth turn, switch, independent positions, follow, release")


func _mouse_button(point: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = point
	click.pressed = pressed
	root.push_input(click, true)


func _test_stack_toggle(ocean) -> void:
	var boat = ocean.boat
	assert(not boat.pure_stack)
	var water: Vector2 = ocean.project(boat.at + Vector2(0, 6) * boat.CELL)
	_mouse_button(water, true)
	_mouse_button(water, false)
	for i in 12:
		ocean.advance(1.0 / 60, Vector2.ZERO)
	var route: Array = boat.route.duplicate()
	var motion := [boat.at, boat.angle, boat.speed, boat.sway, ocean.camera]
	assert(not route.is_empty() and not boat.stopped)
	var button: Vector2 = ocean.get_node("HUD/BoatMode").get_rect().get_center()
	_mouse_button(button, true)
	assert(not ocean.dragging)
	_mouse_button(button, false)
	assert(boat.pure_stack and ocean.active == boat and boat.route == route)
	assert(motion == [boat.at, boat.angle, boat.speed, boat.sway, ocean.camera])
	boat.expanded = true
	for i in 30:
		ocean.advance(1.0 / 60, Vector2.ZERO)
	boat._pose_stack()
	var previous: Vector2 = boat.stack.anchor(0)
	for i in range(1, boat.STACK.slice_count):
		var current: Vector2 = boat.stack.anchor(i)
		assert(current.y < previous.y - 1 and current == current.round())
		previous = current
	var key := InputEventKey.new()
	key.keycode = KEY_B
	key.pressed = true
	root.push_input(key, true)
	assert(not boat.pure_stack and boat.expanded and boat.gap == 1.0)
	key.echo = true
	root.push_input(key, true)
	assert(not boat.pure_stack)
	var drag := InputEventMouseMotion.new()
	drag.position = button
	drag.relative = button - ocean.FOCUS
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	_mouse_button(ocean.FOCUS, true)
	root.push_input(drag, true)
	_mouse_button(button, false)
	assert(boat.inspection and not ocean.dragging and not boat.pure_stack)
	print("STACK_OK: HUD hit, uninterrupted course, separated slices, hotkey, key repeat, orbit across HUD")


func _test_edges(ocean) -> void:
	for vessel in [ocean.whale, ocean.boat]:
		ocean._select(vessel)
		vessel.at = vessel.boundary - Vector2(4, 4)
		for i in 180:
			ocean.advance(1.0 / 60, Vector2.ONE)
		assert(vessel.at == vessel.boundary)
		var visible_end: Vector2 = ocean.camera + (ocean.VIEW - ocean.FOCUS) / ocean.PROJECTION
		assert(visible_end.x <= ocean.EDGE.x + 0.01 and visible_end.y <= ocean.EDGE.y + 0.01)
	print("LIMITS_OK: world and camera bounds")
