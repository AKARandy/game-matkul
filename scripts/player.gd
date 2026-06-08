extends CharacterBody3D

@export var walk_speed:        float = 3.5
@export var run_speed:         float = 6.5
@export var crouch_speed:      float = 1.5
@export var mouse_sensitivity: float = 0.20

@onready var camera:       Camera3D = $Camera3D
@onready var interact_ray: RayCast3D = $Camera3D/InteractRay

const GRAVITY: float = -9.8

var _crouching:  bool             = false
var _inventory:  Dictionary       = {"na": false, "cl": false}
var _crafted:    bool             = false
var _run_sound_accum: float       = 0.0

func _ready() -> void:
	add_to_group("player")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x * mouse_sensitivity))
		camera.rotate_x(deg_to_rad(-event.relative.y * mouse_sensitivity))
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))

	if event.is_action_pressed("interact"):
		_try_interact()

	if event.is_action_pressed("crouch"):
		_toggle_crouch()

	if event.is_action_pressed("ui_cancel"):
		var mode := Input.get_mouse_mode()
		Input.set_mouse_mode(
			Input.MOUSE_MODE_VISIBLE if mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var running: bool = Input.is_action_pressed("run") and not _crouching
	var spd: float    = run_speed if running else (crouch_speed if _crouching else walk_speed)

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_forward", "move_back")
	)
	var dir := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd

	if running and velocity.length() > 0.5:
		_run_sound_accum += delta
		if _run_sound_accum >= 0.4:   # tiap 0.4 detik emit suara lari
			_run_sound_accum = 0.0
			_emit_sound(global_position, 15.0)

	move_and_slide()

func _toggle_crouch() -> void:
	_crouching = not _crouching
	camera.position.y = 1.2 if _crouching else 1.6

func _try_interact() -> void:
	if not interact_ray.is_colliding():
		return
	var hit: Node = interact_ray.get_collider()
	if hit.is_in_group("item_na"):
		_inventory["na"] = true
		hit.queue_free()
	elif hit.is_in_group("item_cl"):
		_inventory["cl"] = true
		hit.queue_free()
	elif hit.is_in_group("lab_station"):
		_try_craft()
	elif hit.is_in_group("locker"):
		_emit_sound(global_position, 30.0)
		hit.call("toggle")
	elif hit.is_in_group("door"):
		hit.call("open")

func _try_craft() -> void:
	if _crafted or not (_inventory["na"] and _inventory["cl"]):
		return
	_crafted = true
	_inventory["na"] = false
	_inventory["cl"] = false
	print("[PLAYER] NaCl berhasil disintesis! Ghost teralert!")
	_emit_sound(global_position, 50.0)
	# Final Rush: 3 detik lalu paksa Menace ke max
	await get_tree().create_timer(3.0).timeout
	DirectorAI.add_menace(200.0)

func _emit_sound(from_pos: Vector3, amount: float) -> void:
	var ghost = get_tree().get_first_node_in_group("ghost")
	if ghost:
		ghost.notify_sound(from_pos, amount)

func get_inventory() -> Dictionary:
	return _inventory
