extends Sprite2D
## A pose is assembled bottom-up from a south-facing atlas of 64 px sections.
## Rotate *before* flattening each section; height only offsets the screen Y.

const CELL := 64
const FACES := {"smile": 32, "laugh": 128, "determined": 144, "concern": 160, "neutral": 176}
const BODY_HEIGHT := 64
const ARM_HEIGHT := 24
const BOOT_HEIGHT := 16

var atlas: Texture2D
var _buffer: SubViewport
var _slices: Node2D
var face := 32
var _angle := 0.0
var _step := 0.0
var _swing := 0.0
var _wave := 0.0
var _cheer := 0.0
var _portrait := false


func setup(id: String, portrait := false, expression := "smile") -> void:
	if _buffer == null:
		# Composite at one pixel per layer before scaling. Scaling the individual
		# layers at fractional window sizes makes alternating dark scanlines.
		_buffer = SubViewport.new()
		_buffer.size = Vector2i(72, 76)
		_buffer.transparent_bg = true
		_buffer.disable_3d = true
		_buffer.gui_disable_input = true
		add_child(_buffer)
		_slices = Node2D.new()
		_slices.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_slices.position = Vector2(36, 68)
		_slices.draw.connect(_draw_slices)
		_buffer.add_child(_slices)
		centered = false
		offset = -_slices.position
		texture = _buffer.get_texture()
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	atlas = load("res://assets/diorama/%s.png" % id)
	_portrait = portrait
	face = FACES[expression]
	if portrait:
		_angle = -0.24
		scale = Vector2.ONE * 4.65
		position = Vector2(104, 295)
	else:
		scale = Vector2.ONE * (2.14 if id == "traveler" else 2.34)
	_rebuild()


func pose(heading: Vector2, moving: bool, action: String, frame: int) -> void:
	var angle := -0.22
	if not heading.is_zero_approx():
		angle = Vector2.DOWN.angle_to(heading * Vector2(1, 2))
	var step := sin(TAU * frame / 8.0) if moving else 0.0
	var swing := cos(TAU * frame / 8.0) if moving else 0.0
	var wave := (9.0 if frame == 0 else 14.0) if action == "wave" else 0.0
	var cheer := (7.0 if frame == 0 else 13.0) if action == "celebrate" else 0.0
	var expression: int = FACES.laugh if cheer > 0 or (action == "idle" and frame == 1) else FACES.smile
	if is_equal_approx(angle, _angle) and step == _step and swing == _swing and wave == _wave and cheer == _cheer and face == expression:
		return
	_angle = angle
	_step = step
	_swing = swing
	_wave = wave
	_cheer = cheer
	face = expression
	_rebuild()


func _rebuild() -> void:
	_buffer.render_target_update_mode = SubViewport.UPDATE_ONCE
	_slices.queue_redraw()


func _draw_slices() -> void:
	var plane := Transform2D(_angle, Vector2.ZERO).scaled(Vector2(1.0, 0.26 if _portrait else 0.46))
	var left_first := plane.x.y >= 0.0
	for h in range(BODY_HEIGHT):
		_limb(plane, h, -1 if left_first else 1)
		var index := face + h - 32 if h >= 32 and h < 48 else h
		_section(plane, h, index, Vector2.ZERO)
		_limb(plane, h, 1 if left_first else -1)


func _limb(plane: Transform2D, h: int, side: int) -> void:
	var stride := side * _step
	var leg := h - roundi(maxf(side * _swing, 0) * 3.0)
	if leg >= 0 and leg < BOOT_HEIGHT:
		_section(plane, h, 112 + leg, Vector2(side * 4, stride * 6 * (1.0 - leg / 16.0)))
	var raise_by := _cheer + (_wave if side < 0 else 0.0)
	var arm := h - 10 - roundi(raise_by * 0.55)
	if arm >= 0 and arm < ARM_HEIGHT:
		var hand := Vector2(side * (10.0 + raise_by * 0.35), -stride * (18 - arm) * 0.32)
		_section(plane, h, (64 if side < 0 else 88) + arm, hand)


func _section(plane: Transform2D, h: int, index: int, anchor: Vector2) -> void:
	plane.origin = Vector2.UP * h
	_slices.draw_set_transform_matrix(plane)
	var src := Rect2((index % 8) * CELL, floori(index / 8.0) * CELL, CELL, CELL)
	_slices.draw_texture_rect_region(atlas, Rect2(anchor - Vector2(32, 32), src.size), src)
