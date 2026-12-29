class_name Plop
extends Node3D
## The ball's character: body, face, hands, feet and hat. It only watches the
## ball. Nothing here changes the physics.

enum Mood { CALM, FALLING, SLEEPY, ASLEEP, HURT, JOY, DIZZY, SCARED }

const SHADER := preload("res://shaders/plop.gdshader")
const RADIUS := RodSpec.BALL_RADIUS
## Face numbers per mood: eye size, pupil size, eyelid, mouth open, curve, width.
const FACES := {
	Mood.CALM: [1.0, 1.0, 0.0, 0.0, 1.0, 1.0],
	Mood.FALLING: [1.18, 0.75, 0.0, 0.95, 1.0, 0.9],
	Mood.SLEEPY: [1.0, 1.0, 0.55, 0.45, 0.0, 0.6],
	Mood.ASLEEP: [1.0, 1.0, 0.97, 0.3, 0.0, 0.45],
	Mood.HURT: [1.0, 1.0, 0.0, 0.8, 0.0, 0.8],
	Mood.JOY: [1.0, 1.0, 0.0, 1.0, 1.0, 1.15],
	Mood.DIZZY: [1.0, 1.0, 0.0, 0.0, -0.8, 1.0],
	Mood.SCARED: [1.28, 0.5, 0.0, 0.35, 0.0, 1.3],
}
const EYE_MODES := {Mood.HURT: 1, Mood.JOY: 2, Mood.DIZZY: 3}

var mood := Mood.CALM
## Set by the game: brighter, with a happier fall.
var on_a_roll := false

var _ball: Ball
var _face := [1.0, 1.0, 0.0, 0.0, 1.0, 1.0]
var _look := Vector2.ZERO
var _spin := Basis.IDENTITY
var _stretch := 0.0
var _stretch_speed := 0.0
var _run := 0.0
var _time := 0.0
var _blink := 2.0
var _scared := 0.0
var _dizzy := 0.0
var _hurt_time := 0.0
var _ending := false
var _limbs: Array[MeshInstance3D] = []
var _hat: Node3D
var _hat_id := ""

@onready var _body := MeshInstance3D.new()
@onready var _material := ShaderMaterial.new()


func _ready() -> void:
	_ball = get_parent()
	# Placed by hand every frame from the ball's smoothed position.
	top_level = true
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	_material.shader = SHADER
	_body.mesh = sphere
	_body.material_override = _material
	add_child(_body)
	for i in 4:
		var limb := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.1 if i < 2 else 0.11
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 14
		mesh.rings = 7
		limb.mesh = mesh
		# White gloves, red shoes.
		limb.material_override = Candy.material(Color("ffffff") if i < 2 else Color("ff4b5c"), 0.6, 0.12)
		add_child(limb)
		_limbs.append(limb)
	dress("hat", SaveGame.worn.hat)
	dress("flavour", SaveGame.worn.flavour)


## Shows an item from the shop. Trails belong to Fx.
func dress(shelf: String, id: String) -> void:
	if shelf == "hat":
		_wear_hat(id)
	elif shelf == "flavour":
		var flavour := Shop.find("flavour", id)
		_material.set_shader_parameter("body", Color(flavour.body))
		_material.set_shader_parameter("stripe", Color(flavour.stripe))


func _wear_hat(id: String) -> void:
	if id == _hat_id:
		return
	_hat_id = id
	if _hat:
		_hat.queue_free()
	_hat = Hats.build(id)
	_body.add_child(_hat)
	_hat.position.y = RADIUS * 0.93
	_hat.scale = Vector3.ONE * RADIUS


func reset() -> void:
	mood = Mood.CALM
	on_a_roll = false
	_ending = false
	_scared = 0.0
	_dizzy = 0.0
	_stretch = 0.0
	_stretch_speed = 0.0
	_hurt_time = 0.0
	dress("hat", SaveGame.worn.hat)
	dress("flavour", SaveGame.worn.flavour)
	show()


## `speed` in metres per second. Harder landings squash more.
func squash(speed: float) -> void:
	_stretch_speed = -minf(speed, 6.0) * 2.1


func scare() -> void:
	_scared = 0.7


func end(final_mood: Mood) -> void:
	mood = final_mood
	_ending = true
	_hurt_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := _ball.get_global_transform_interpolated().origin
	var tangent := Vector3(at.z, 0.0, -at.x).normalized()
	var roll := _ball.linear_velocity.dot(tangent)
	var falling := -_ball.linear_velocity.y
	var air := _ball.is_airborne()
	var ground_speed := 0.0
	if _ball.is_running() and not air:
		# Turning the rod under Plop makes him run on the spot.
		ground_speed = roll - _ball.rod().lane_speed()
	_choose_mood(delta, air, falling)

	# Stretch while falling, squash on landing, on a loose spring.
	var goal := clampf(falling * 0.035, -0.12, 0.16) if air else 0.0
	_stretch_speed += ((goal - _stretch) * 260.0 - _stretch_speed * 13.0) * minf(delta, 0.033)
	_stretch = clampf(_stretch + _stretch_speed * minf(delta, 0.033), -0.45, 0.35)
	var breathe := sin(_time * (1.6 if mood == Mood.ASLEEP else 3.0)) * (0.05 if mood == Mood.ASLEEP else 0.012)
	var tall := 1.0 + _stretch + breathe
	var wide := 1.0 / sqrt(maxf(tall, 0.3))

	global_rotation = Vector3(0.0, camera.global_rotation.y, 0.0)
	var offset := Vector3(0.0, -RADIUS * (1.0 - tall) if not air else 0.0, 0.0)
	var lean := clampf(-ground_speed * 0.07, -0.3, 0.3)
	if mood == Mood.JOY and _ending:
		offset.y += absf(sin(_time * 7.0)) * 0.45
		lean = sin(_time * 7.0) * 0.25
	elif mood == Mood.ASLEEP:
		lean = 0.25 + sin(_time * 1.6) * 0.05
	if mood == Mood.HURT:
		# Thrown at the screen, then out of the picture.
		_hurt_time += delta / maxf(Engine.time_scale, 0.01)
		var t := _hurt_time
		offset += Vector3(0.0, 5.2 * t - 8.5 * t * t, 3.2 * t)
		lean = t * 7.0
		visible = t < 1.6
	global_position = at + global_basis * offset
	_body.scale = Vector3(wide, tall, wide)
	# Tipped back a little, so the face looks at the camera above.
	_body.rotation = Vector3(-0.3 if mood != Mood.ASLEEP else 0.05, 0.0, lean)

	_spin = Basis(Vector3.BACK, ground_speed * delta / RADIUS) * _spin
	_spin = _spin.orthonormalized()
	_material.set_shader_parameter("spin", _spin)
	_move_limbs(delta, air, ground_speed, tall)
	_draw_face(delta, at)
	if _hat and _hat.has_node("Spin"):
		_hat.get_node("Spin").rotate_y(delta * (32.0 if air else 6.0 + absf(ground_speed) * 8.0))


func _choose_mood(delta: float, air: bool, falling: float) -> void:
	_scared -= delta
	if _ending:
		return
	var rod_speed := absf(_ball.rod().speed) if _ball.is_running() else 0.0
	_dizzy = clampf(_dizzy + (delta if rod_speed > 3.6 else -delta * 0.8), 0.0, 1.9)
	if _dizzy > 1.1:
		mood = Mood.DIZZY
	elif _scared > 0.0:
		mood = Mood.SCARED
	elif _ball.is_sleepy():
		mood = Mood.SLEEPY
	elif air and falling > 1.0:
		mood = Mood.JOY if on_a_roll else Mood.FALLING
	else:
		mood = Mood.CALM


func _draw_face(delta: float, at: Vector3) -> void:
	var target: Array = FACES[mood]
	for i in _face.size():
		_face[i] = lerpf(_face[i], target[i], 1.0 - exp(-18.0 * delta))
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.5, 4.0)
	var lid: float = maxf(_face[2], 1.0 if _blink < 0.1 else 0.0)

	# Plop looks at the closest way down. A quiet hint for the player.
	var want := Vector2.ZERO
	if _ball.is_running():
		var turn := _ball.rod().angle_to_gap(at, _ball.next_layer)
		want = Vector2(clampf(turn * 1.3, -1.0, 1.0), -0.7)
	else:
		want = Vector2(sin(_time * 0.9), sin(_time * 0.6) * 0.3 - 0.2)
	_look = _look.lerp(want, 1.0 - exp(-10.0 * delta))
	var names := ["eye_size", "pupil_size", "lid", "mouth_open", "mouth_curve", "mouth_width"]
	for i in names.size():
		_material.set_shader_parameter(names[i], lid if i == 2 else _face[i])
	_material.set_shader_parameter("look", _look)
	_material.set_shader_parameter("eye_mode", EYE_MODES.get(mood, 0))
	_material.set_shader_parameter("glow", 0.25 + 0.15 * sin(_time * 14.0) if on_a_roll else 0.0)


func _move_limbs(delta: float, air: bool, ground_speed: float, tall: float) -> void:
	_run += ground_speed * delta * 9.0
	var running := clampf(absf(ground_speed) / 1.2, 0.0, 1.0)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var goal: Vector3
		if i < 2:
			goal = Vector3(s * 0.36, -0.04, 0.12)
			if mood == Mood.JOY:
				goal = Vector3(s * 0.34, 0.27 + 0.08 * sin(_time * 16.0 + i * 2.0), 0.08)
			elif air:
				goal = Vector3(s * (0.4 + 0.04 * sin(_time * 31.0)), 0.16 + 0.13 * sin(_time * 34.0 + i * PI), 0.06)
			elif mood == Mood.ASLEEP or mood == Mood.SLEEPY:
				goal = Vector3(s * 0.31, -0.2, 0.17)
			else:
				goal += Vector3(sin(_run + i * PI) * 0.12, 0.05 * running, 0.06) * running
		else:
			goal = Vector3(s * 0.15, -0.29 * tall, 0.1)
			if air:
				goal = Vector3(s * 0.17 + 0.05 * sin(_time * 20.0 + i * PI), -0.33 + 0.05 * cos(_time * 20.0 + i * PI), 0.05)
			else:
				goal += Vector3(sin(_run + i * PI) * 0.15, maxf(0.0, cos(_run + i * PI)) * 0.1, 0.02) * running
		_limbs[i].position = _limbs[i].position.lerp(goal, 1.0 - exp(-26.0 * delta))
