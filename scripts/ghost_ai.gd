extends CharacterBody3D

# Replikasi Pathfinding.cs dari AlienAIModel — FSM 5 state
enum State { PATROL, INVESTIGATE, CHASE, SEARCH, RETREAT }

var state: State = State.PATROL

@onready var nav_agent:    NavigationAgent3D = $NavigationAgent3D
@onready var fov:          Node3D            = $GhostFOV
@onready var search_timer: Timer             = $SearchTimer

@export var patrol_waypoints: Array[NodePath] = []
@export var speed_patrol: float = 2.5
@export var speed_chase:  float = 5.5

const GRAVITY:         float = -9.8
const PROXIMITY_RANGE: float = 3.0   # meter — memicu +5 menace/detik

var _waypoints:     Array[Node3D] = []
var _wp_index:      int           = 0
var _last_known:    Vector3       = Vector3.ZERO
var _player:        CharacterBody3D
var _escape_count:  int           = 0   # replikasi seenCount
var _was_seen:      bool          = false

func _ready() -> void:
	add_to_group("ghost")
	for path in patrol_waypoints:
		_waypoints.append(get_node(path))
	nav_agent.max_speed = speed_patrol

	DirectorAI.ghost_retreat.connect(_on_retreat)
	DirectorAI.ghost_resume.connect(_on_resume)
	search_timer.timeout.connect(_on_search_timeout)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	if not _player:
		var nodes = get_tree().get_nodes_in_group("player")
		if not nodes.is_empty():
			_player = nodes[0]
		move_and_slide()
		return

	var sees: bool = fov.can_see_player()

	# Menace proximity — selalu aktif
	var dist: float = global_position.distance_to(_player.global_position)
	if dist <= PROXIMITY_RANGE:
		DirectorAI.add_menace(5.0 * delta)

	# Hitung escape (replikasi seenCount)
	if sees and not _was_seen:
		_was_seen = true
	elif not sees and _was_seen:
		_was_seen = false
		_escape_count += 1
		if _escape_count >= 5:
			_unlock_speed()
		# Setiap 3 escape: expand peripheral FOV
		if _escape_count % 3 == 0:
			fov.expand_peripheral(0.5)

	match state:
		State.PATROL:
			_do_patrol()
			if sees:
				_change_state(State.CHASE)

		State.INVESTIGATE:
			_navigate_to(_last_known)
			if sees:
				_change_state(State.CHASE)
			elif nav_agent.is_navigation_finished():
				_change_state(State.PATROL)

		State.CHASE:
			_navigate_to(_player.global_position)
			DirectorAI.add_menace(25.0 * delta)
			if not sees:
				_last_known = _player.global_position
				_change_state(State.SEARCH)

		State.SEARCH:
			_navigate_to(_last_known)
			if sees:
				_change_state(State.CHASE)

		State.RETREAT:
			var away := (global_position - _player.global_position).normalized()
			_navigate_to(global_position + away * 8.0)

	_apply_nav_velocity()

func _apply_nav_velocity() -> void:
	if nav_agent.is_navigation_finished():
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		var next := nav_agent.get_next_path_position()
		var dir  := (next - global_position).normalized()
		velocity.x = dir.x * nav_agent.max_speed
		velocity.z = dir.z * nav_agent.max_speed
	move_and_slide()

func _navigate_to(target: Vector3) -> void:
	nav_agent.target_position = target

func _do_patrol() -> void:
	if _waypoints.is_empty():
		return
	_navigate_to(_waypoints[_wp_index].global_position)
	if nav_agent.is_navigation_finished():
		_wp_index = (_wp_index + 1) % _waypoints.size()

func _change_state(new_state: State) -> void:
	if state == State.SEARCH:
		search_timer.stop()
	state = new_state
	match new_state:
		State.CHASE:
			nav_agent.max_speed = speed_chase
		State.PATROL, State.INVESTIGATE, State.RETREAT:
			nav_agent.max_speed = speed_patrol
		State.SEARCH:
			search_timer.start(8.0)

func _unlock_speed() -> void:
	speed_chase += 1.5
	nav_agent.max_speed = speed_chase if state == State.CHASE else speed_patrol

# Dipanggil oleh player saat membuat suara
func notify_sound(from_pos: Vector3, menace_amount: float) -> void:
	DirectorAI.add_menace(menace_amount)
	if state == State.PATROL or state == State.SEARCH:
		_last_known = from_pos
		_change_state(State.INVESTIGATE)

func _on_retreat() -> void:
	_change_state(State.RETREAT)

func _on_resume() -> void:
	_change_state(State.PATROL)

func _on_search_timeout() -> void:
	if state == State.SEARCH:
		_change_state(State.PATROL)
