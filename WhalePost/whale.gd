extends "res://vessel.gd"

const BODY := preload("res://art/whale.png")
const FINS := preload("res://art/fins.png")
const RED := Color("fa4939")
const RUBY := Color("ac3045")
const BLUE := Color("136fab")
const WOOD := Color("904639")
const TAN := Color("dfa45d")
const GREEN := Color("186559")
const LEAF := Color("32ae6e")
const MINT := Color("abea75")
const LEVELS := [1, 5, 10, 16, 20, 22, 27, 31, 34]
const TOWN := [
	["tower", -54, 24], ["post", 47, 22], ["blue", -26, 25], ["tree", 18, 34],
	["market", -51, -24], ["home", -22, -27], ["blue", 32, -28], ["market", 61, -17],
	["tree", -72, 9], ["tree", -64, 35], ["tree", -74, -12], ["tree", -40, -37],
	["tree", -20, 38], ["tree", 68, 21], ["tree", 70, 7], ["tree", 42, 40],
	["tree", 56, -34], ["tree", 15, -35], ["tree", -44, 10], ["tree", 19, 9],
]

var plane := Transform2D.IDENTITY
var tail_angle := angle


func _ready() -> void:
	cruising_speed = 76
	turn_rate = 2.65
	stern_offset = 170
	wake_width = 29


func advance(dt: float, direction := Vector2.ZERO) -> void:
	super(dt, direction)
	tail_angle = lerp_angle(tail_angle, angle, 1.0 - exp(-5.0 * dt))


func _stamp_slice(atlas: Texture2D, source: Rect2, basis: Transform2D, pivot: Vector2) -> void:
	draw_set_transform_matrix(basis)
	draw_texture_rect_region(atlas, Rect2(-pivot, source.size), source)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _height(layer: int) -> float:
	return LEVELS[layer] + (layer - 4) * gap * 7.0


func _fin(tail: bool, side: int) -> void:
	var anchor := Vector2(-85, 0) if tail else Vector2(37, side * 44)
	var joint := plane * anchor
	var beat := sin(clock * (2.2 + speed * 0.018))
	var yaw := tail_angle + beat * 0.14 if tail else angle + side * 0.18 * beat
	var along := Vector2.from_angle(yaw)
	var basis := Transform2D(along * PROJECTION, -along.orthogonal() * PROJECTION * side, joint)
	basis.x.y += beat * (0.10 if tail else 0.05)
	var pivot := Vector2(116, 64) if tail else Vector2(109, 25)
	for i in 2:
		basis.origin = joint - Vector2(0, 1 + 5 * i)
		_stamp_slice(FINS, Rect2(i * 128, 0 if tail else 128, 128, 128), basis, pivot)


func _body() -> void:
	var forward := Vector2.from_angle(angle)
	plane = Transform2D(forward * PROJECTION, -forward.orthogonal() * PROJECTION, center)
	plane.y.y += sin(clock * 1.8) * 0.014 + turn * 0.018
	plane.x.y += sin(clock * 1.4) * 0.012
	for j in 80:
		var phase := j * TAU / 80
		var offset := Vector2(123 * cos(phase) + 7, 70 * sin(phase)).rotated(angle)
		var p := (offset + offset.normalized() * (4 + 2 * sin(phase * 10 + clock * 3))) * PROJECTION
		_box(p, 7, 3, TEAL)
		if sin(phase * 14 + clock * 4) > 0:
			_box(p + Vector2(1, -2), 5, 3, CREAM)
	_fin(true, 1)
	_fin(false, -1)
	_fin(false, 1)
	var basis := plane
	for i in LEVELS.size():
		basis.origin = center - Vector2(0, _height(i))
		_stamp_slice(BODY, Rect2(i % 3 * 256, i / 3 * 160, 256, 160), basis, Vector2(128, 80))
	for side in [-1, 1]:
		var cheek := Vector2(98, 50 * side)
		if Vector2(0.58, side).rotated(angle).y < 0.25:
			continue
		var eye := plane * cheek - Vector2(0, _height(3))
		var blink := fmod(clock, 5.2) > 5.04
		_box(eye - Vector2(6, 1 if blink else 4), 12, 3 if blink else 10, INK)
		if not blink:
			_box(eye - Vector2(4, 6), 8, 14, INK)
			_box(eye - Vector2(3, 4), 4, 4, Color.WHITE)
		_box(eye + Vector2(7 * side, 4), 6, 2, Color("ff9171"))


func _block(origin: Vector2, width: int, length: int, height: int, side: Color, top: Color) -> void:
	var basis := plane
	var size := Vector2(width, length)
	var up := Vector2.UP + plane.y * sway * 0.05
	for h in [0, 2, height - 1, height]:
		basis.origin = (origin + h * up).round()
		draw_set_transform_matrix(basis)
		draw_rect(Rect2(-size / 2, size), INK if not h else top if h == height else side)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _building(kind: String, p: Vector2) -> void:
	var up := Vector2.UP + plane.y * sway * 0.05
	if kind == "tree":
		_box(p - Vector2(2, 7), 5, 8, WOOD)
		_block(p + up * 5, 15, 14, 5, GREEN, LEAF)
		_block(p + up * 10, 11, 11, 5, LEAF, MINT)
	elif kind == "tower":
		_block(p, 24, 24, 5, WOOD, TAN)
		for i in 4:
			var w := 22 - i * 2
			var stripe := RED if i % 2 else CREAM
			_block(p + up * (5 + i * 7), w, w, 7, stripe, stripe)
		_block(p + up * 33, 20, 20, 4, INK, BLUE)
		_block(p + up * 37, 13, 13, 8, SUN, CREAM)
		_block(p + up * 45, 18, 18, 4, RUBY, RED)
		_block(p + up * 49, 10, 10, 4, RED, Color("ff9470"))
		var flag := p + up * 63
		_box(flag, 2, 11, INK)
		_sprite(flag - Vector2(-2, 4), 71 + 13 * (int(clock * 7) % 3), 0, 13, 15)
	elif kind == "market":
		_block(p, 18, 13, 5, WOOD, TAN)
		for j in range(-2, 3):
			var post := p + plane.x * j * 4
			_box(post - Vector2(1, 11), 2, 10, WOOD)
			_block(post + up * 10, 4, 15, 4, RUBY, CREAM if j % 2 else RED)
	else:
		var post := kind == "post"
		var w := 31 if post else 21
		var roof := Color("339cc3") if kind == "blue" else RED
		var eave := BLUE if kind == "blue" else RUBY
		_block(p, w, 19, 4, WOOD, TAN)
		_block(p + up * 4, w - 2, 17, 10, CREAM, CREAM)
		for side in [-1, 1]:
			var offset := plane.x * (w / 2 - 2) * signf(plane.x.y)
			if absf(plane.y.x) > 0.45:
				_box(p + offset + plane.y * (side * 4) + up * 11 - Vector2(2, 0), 4, 6, BLUE)
			if absf(plane.x.x) > 0.45:
				_box(p + plane.y * signf(plane.y.y) * 8 + plane.x * (side * w / 4) + up * 11 - Vector2(2, 0), 4, 6, BLUE)
		_block(p + up * 14, w + 4, 23, 4, eave, roof)
		_block(p + up * 18, w, 15, 5, eave, roof)
		_block(p + up * 23, w - 5, 7, 4, roof, Color("80d6db") if kind == "blue" else Color("ff8562"))
		if post:
			_sprite(p + up * 38 - Vector2(9, 0), 48, 0, 19, 13)


func _town() -> void:
	var street := center - Vector2(0, _height(8))
	var objects := []
	for obj in TOWN:
		objects.append([obj[0], street + plane.basis_xform(Vector2(obj[1], obj[2]))])
	for i in 3:
		var extent := 57 if i == 1 else 14
		var walk := Vector2(extent * sin(clock * 0.65 + i * 2.1), (i - 1) * 22)
		objects.append(["cat", street + plane.basis_xform(walk)])
	objects.sort_custom(func(a, b): return a[1].y < b[1].y)
	for obj in objects:
		if obj[0] == "cat":
			_sprite(obj[1] - Vector2(6, 15 + roundf(sin(clock * 9))), 0, 0, 13, 16)
		else:
			_building(obj[0], obj[1])


func _draw() -> void:
	_draw_wake()
	_body()
	_town()
	var spray := fmod(clock, 6.5)
	if spray < 1.4:
		var spout := plane * Vector2(99, 0) - Vector2(0, _height(4))
		for j in range(-5, 6):
			var t := clampf(spray - absf(j) * 0.04, 0, 1)
			if t > 0 and t < 1:
				_box(spout + Vector2(j * 4 * t, -sin(t * PI) * (46 - absf(j) * 3)), 4, 6, TEAL if j % 2 else CREAM)
