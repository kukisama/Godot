extends "res://pixels.gd"

const CELL := 16.0
const HALF_MAP := Vector2i(96, 72)
const REEFS := [
	Vector2i.ZERO, Vector2i(-55, -21), Vector2i(-9, -42), Vector2i(20, -18),
	Vector2i(46, -46), Vector2i(76, -16), Vector2i(-73, -54), Vector2i(-38, -54),
	Vector2i(-75, 13), Vector2i(-47, 35), Vector2i(-19, 55), Vector2i(-23, 15),
	Vector2i(20, 36), Vector2i(49, 8), Vector2i(65, 49), Vector2i(3, 58),
]

var grid := AStarGrid2D.new()
var route: Array[Vector2i] = []
var ports: Array[Vector2i] = []
var port := 0
var at := Vector2.ZERO
var angle := 2.86
var heading := angle
var turn := 0.0
var sway := 0.0
var spring := 0.0
var speed := 0.0
var clock := 0.0
var stopped := true
var inspection := false
var expanded := false
var gap := 0.0
var wake: Array[Vector2] = []
var center := Vector2.ZERO
var custom_course := false
var cruising_speed := 115.0
var turn_rate := 4.7
var stern_offset := 26.0
var wake_width := 14.0
var boundary := Vector2.ZERO
var _occupied: Array[Vector2i] = []
var _manual := false
var _velocity := Vector2.ZERO


func configure(start: Vector2, clearance: int, radius: int) -> void:
	at = start
	var limit := HALF_MAP - Vector2i.ONE * clearance
	boundary = Vector2(limit) * CELL
	grid.region = Rect2i(-limit, limit * 2 + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for rock in REEFS:
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var cell: Vector2i = rock + Vector2i(x, y)
				if grid.is_in_boundsv(cell) and Vector2(x, y).length() < radius:
					grid.set_point_solid(cell)
	var loop := radius + 1
	ports = [Vector2i(-loop, 0), Vector2i(0, -loop), Vector2i(loop, 0), Vector2i(0, loop)]


func avoid_parked(other: Vector2) -> void:
	# Rebuild only the temporary obstacle. The inactive vessel stays at its mooring.
	for cell in _occupied:
		grid.set_point_solid(cell, false)
	_occupied.clear()
	var origin := Vector2i((other / CELL).round())
	var here := Vector2i((at / CELL).round())
	for x in range(-8, 9):
		for y in range(-8, 9):
			var cell := origin + Vector2i(x, y)
			if not grid.is_in_boundsv(cell) or cell == here or grid.is_point_solid(cell):
				continue
			if (Vector2(cell) * CELL).distance_to(other) < 128:
				grid.set_point_solid(cell)
				_occupied.append(cell)
	route.clear()


func _sail_to(goal: Vector2i, manual := false) -> void:
	var start := Vector2i((at / CELL).round())
	if not grid.is_in_boundsv(goal) or grid.is_point_solid(goal) or goal == start:
		return
	var path := grid.get_id_path(start, goal)
	if path.is_empty():
		return
	path.pop_front()
	route = path
	custom_course = manual
	_manual = false
	_velocity = Vector2.ZERO
	inspection = false
	stopped = false


func _resume() -> void:
	inspection = false
	stopped = false
	if route.is_empty():
		_patrol()


func _patrol() -> void:
	for attempt in ports.size():
		_sail_to(ports[port])
		if not route.is_empty():
			return
		port = (port + 1) % ports.size()
	park()


func park() -> void:
	stopped = true
	_manual = false
	inspection = false
	speed = 0
	_velocity = Vector2.ZERO
	heading = angle
	turn = 0.0


func _helm(dt: float, direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		if not _manual:
			route.clear()
			_manual = true
			stopped = false
			inspection = false
		heading = direction.angle()
	var alignment := maxf(0.2, cos(angle_difference(angle, heading)))
	var target := direction.normalized() * cruising_speed * alignment
	_velocity = _velocity.move_toward(target, dt * cruising_speed * 3.8)
	var previous := at
	# Slide along a shore instead of locking both axes on a diagonal approach.
	for axis in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		var candidate := at
		candidate[axis] += _velocity[axis] * dt
		candidate = candidate.clamp(-boundary, boundary)
		if not grid.is_point_solid(Vector2i((candidate / CELL).round())):
			at = candidate
	speed = at.distance_to(previous) / dt
	if direction == Vector2.ZERO and _velocity.is_zero_approx():
		park()


func _follow_path(dt: float) -> void:
	speed = move_toward(speed, cruising_speed, dt * cruising_speed * 2.5)
	var next := Vector2(route[0]) * CELL
	var ahead := next
	if route.size() > 1:
		ahead = next.move_toward(Vector2(route[1]) * CELL, maxf(0.0, CELL - at.distance_to(next)))
	heading = at.angle_to_point(ahead)
	at = at.move_toward(next, speed * dt)
	if at == next:
		route.pop_front()
		if route.is_empty():
			if custom_course:
				park()
			else:
				port = (port + 1) % ports.size()
				_patrol()


func advance(dt: float, direction := Vector2.ZERO) -> void:
	clock += dt
	gap = move_toward(gap, 1.0 if expanded else 0.0, dt * 2.4)
	if direction != Vector2.ZERO or _manual:
		_helm(dt, direction)
	elif not stopped and not inspection and not route.is_empty():
		_follow_path(dt)
	var steer := angle_difference(angle, heading)
	var desired := clampf(steer * 6.5, -turn_rate, turn_rate)
	turn = move_toward(turn, desired, dt * turn_rate * 5)
	angle = wrapf(angle + turn * dt, -PI, PI)
	# Give higher slices a delayed response to the change of course.
	spring += (-turn * 22 - 40 * sway - 6.4 * spring) * dt
	sway += spring * dt
	center = Vector2(0, roundf(1.6 * sin(clock * 2.5)))
	var stern := at - Vector2.from_angle(angle) * stern_offset
	if speed > 3 and (wake.is_empty() or wake.back().distance_to(stern) > 2.5):
		wake.append(stern)
	if wake.size() > 56 or (speed <= 3 and not wake.is_empty()):
		wake.pop_front()
	queue_redraw()


func _draw_wake() -> void:
	for i in range(1, wake.size()):
		var tangent := wake[i].direction_to(wake[i - 1]).orthogonal()
		var age := wake.size() - i
		for side in [-1.0, 1.0]:
			var offset: Vector2 = tangent * side * (wake_width + age * 0.45 + sin(age * 1.4))
			var p := (wake[i] + offset - at) * PROJECTION
			_box(p, 5, 2, TEAL if age < 31 else Color("12b2be"))
			if age < 22 and i % 3:
				_box(p - Vector2(1, 1), 3, 2, CREAM)
