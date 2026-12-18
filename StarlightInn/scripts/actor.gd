extends Node2D
## Navigation stays on the original floor. Only the foot point is projected.

const PixelDoll = preload("res://scripts/pixel_doll.gd")

var doll: PixelDoll
var projection := Transform2D.IDENTITY
var _heading := Vector2.ZERO

var actor_id: String = ""
var ground_position := Vector2.ZERO
var facing: String = "down"
var moving: bool = false
var conversing: bool = false
var is_player: bool = false
var sprite: Sprite2D
var shadow: Sprite2D
var frames: Dictionary = {}
var animation_clock: float = 0.0
var idle_clock: float = 0.0
var animation_rate: float = 14.0
var gesture: String = ""
var gesture_time: float = 0.0
var gesture_clock: float = 0.0
var ambient_tint := Color.WHITE
var highlighted: bool = false
var current_frame: int = -1
var current_direction: String = ""


func setup(id: String, player: bool = false) -> void:
	actor_id = id
	is_player = player
	name = id.capitalize()
	shadow = Sprite2D.new()
	shadow.texture = _shadow_texture()
	shadow.position.y = -2.0
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * (1.15 if player else 1.05)
	_apply_lift()
	add_child(sprite)
	if player:
		for direction: String in ["down", "left", "right", "up"]:
			var strip: Array[Texture2D] = []
			for index in range(8):
				strip.append(load("res://assets/sprites/traveler_%s_%d.png" % [direction, index]))
			frames[direction] = strip
	else:
		for direction: String in ["down", "left", "right", "up"]:
			var strip: Array[Texture2D] = []
			for index in range(8):
				strip.append(load("res://assets/sprites/%s_%s_%d.png" % [id, direction, index]))
			frames[direction] = strip
		for action: String in ["idle", "wave", "celebrate"]:
			var strip: Array[Texture2D] = []
			var first: int = 0 if action == "idle" else (4 if action == "wave" else 6)
			var count: int = 4 if action == "idle" else 2
			for index in range(count):
				strip.append(load("res://assets/sprites/%s_%d.png" % [id, first + index]))
			frames[action] = strip
		idle_clock = float(posmod(id.hash(), 100)) / 25.0
	_update_frame()


func set_projection(value: Transform2D) -> void:
	projection = value
	var stacked := value != Transform2D.IDENTITY
	if stacked and doll == null:
		doll = PixelDoll.new()
		add_child(doll)
		doll.setup(actor_id)
	if doll != null:
		doll.visible = stacked
		doll.position.y = sprite.position.y + (56.0 if is_player else 68.0) * sprite.scale.y
	sprite.visible = not stacked
	scale = Vector2(0.78, 0.78) if stacked else Vector2.ONE
	_refresh_tint()
	set_ground_position(ground_position)
	if not _heading.is_zero_approx():
		_face(_heading)
	_update_frame()


func set_ground_position(point: Vector2) -> void:
	ground_position = point
	position = projection * point


func _face(direction: Vector2) -> void:
	_heading = direction
	var screen := projection.basis_xform(direction)
	if absf(screen.x) > absf(screen.y):
		facing = "right" if screen.x > 0.0 else "left"
	else:
		facing = "down" if screen.y > 0.0 else "up"


func set_motion(motion: Vector2, delta: float = 1.0 / 60.0) -> void:
	var was_moving: bool = moving
	moving = motion.length_squared() > 0.001
	if moving:
		conversing = false
		gesture_time = 0.0
		var speed: float = motion.length() / maxf(delta, 0.001)
		var stride: float = 128.0 if is_player else 90.0
		animation_rate = clampf(speed / stride * 8.0, 6.0, 24.0)
		_face(motion)
	if moving != was_moving:
		animation_clock = 0.0
	_update_frame()


func set_conversation(active: bool, look_at: Vector2 = Vector2.ZERO) -> void:
	conversing = active
	set_motion(Vector2.ZERO)
	gesture_time = 0.0
	if active:
		var direction: Vector2 = look_at - ground_position
		if direction.length_squared() > 0.001:
			_face(direction)
	_update_frame()


func set_highlight(active: bool) -> void:
	highlighted = active
	_refresh_tint()


func set_ambient_tint(value: Color) -> void:
	ambient_tint = value
	_refresh_tint()


func _refresh_tint() -> void:
	if sprite != null:
		sprite.modulate = ambient_tint * (Color(1.12, 1.10, 1.0) if highlighted else Color.WHITE)
		if doll != null:
			doll.modulate = sprite.modulate


func play_gesture(action: String, duration: float = 1.7) -> void:
	if is_player or not frames.has(action):
		return
	set_motion(Vector2.ZERO)
	gesture = action
	gesture_time = duration
	gesture_clock = 0.0
	_update_frame()


func _process(delta: float) -> void:
	animation_clock += delta
	idle_clock += delta
	gesture_clock += delta
	gesture_time = maxf(0.0, gesture_time - delta)
	_update_frame()
	if sprite != null:
		var lift := 0.6 * sin(idle_clock * 2.0)
		if moving:
			lift = absf(sin(animation_clock * animation_rate * TAU / 8.0)) * 1.2
		elif gesture_time > 0.0 and gesture == "celebrate" and actor_id in ["eve", "finn"]:
			lift = maxf(0.0, sin(gesture_clock * PI / 0.8)) * (14.0 if actor_id == "finn" else 9.0)
		_apply_lift(lift)


func _apply_lift(lift := 0.0) -> void:
	sprite.position.y = -((56.0 if is_player else 68.0) + lift) * sprite.scale.y
	if doll != null:
		doll.position.y = -lift * sprite.scale.y
	shadow.scale = Vector2.ONE * 0.75 * (1.0 - maxf(0.0, lift) * 0.012)
	shadow.modulate.a = 1.0 - maxf(0.0, lift) * 0.02


func _update_frame() -> void:
	if sprite == null or frames.is_empty():
		return
	var direction: String = facing if moving or is_player or conversing else (gesture if gesture_time > 0.0 else "idle")
	var frame: int = 1 if is_player or conversing else 0
	if moving:
		frame = int(animation_clock * animation_rate) % frames[direction].size()
	elif not is_player and not conversing:
		if gesture_time > 0.0:
			frame = int(gesture_clock * 7.0) % frames[direction].size()
		else:
			var phase: float = fmod(idle_clock, 7.2)
			frame = 0 if phase < 5.0 else (1 if phase < 5.18 else (2 if phase < 6.25 else 3))
	if doll != null and doll.visible:
		var looking := projection.basis_xform(_heading) if moving or is_player or conversing else Vector2.ZERO
		doll.pose(looking, moving, direction, frame)
	if current_frame != frame or current_direction != direction:
		current_frame = frame
		current_direction = direction
		sprite.texture = frames[direction][frame]


static func _shadow_texture() -> ImageTexture:
	var image := Image.create(128, 48, false, Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(128):
			var distance: float = Vector2((x - 63.5) / 63.5, (y - 23.5) / 23.5).length()
			image.set_pixel(x, y, Color(0.015, 0.012, 0.02, pow(maxf(0.0, 1.0 - distance), 1.4) * 0.48))
	return ImageTexture.create_from_image(image)