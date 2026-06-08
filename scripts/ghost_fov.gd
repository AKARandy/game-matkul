extends Node3D

# Replikasi HunterFOV.cs dari AlienAIModel
@export var fov_angle: float = 45.0      # sudut depan (derajat dari center)
@export var fov_range: float = 12.0      # jarak deteksi depan (meter)
@export var back_angle: float = 150.0    # mulai "belakang" (derajat dari forward)
@export var back_range: float = 5.0      # jarak deteksi peripheral belakang

var player: CharacterBody3D

func can_see_player() -> bool:
	if not player:
		var nodes = get_tree().get_nodes_in_group("player")
		if nodes.is_empty():
			return false
		player = nodes[0]

	var to_player: Vector3 = player.global_position - global_position
	var distance: float = to_player.length()

	if distance > max(fov_range, back_range):
		return false

	var flat_forward := Vector3(global_basis.z.x, 0.0, global_basis.z.z)
	var flat_dir    := Vector3(to_player.x, 0.0, to_player.z)

	if flat_forward.length_squared() < 0.001 or flat_dir.length_squared() < 0.001:
		return false

	var angle: float = rad_to_deg(flat_forward.normalized().angle_to(flat_dir.normalized()))

	if distance <= fov_range and angle <= fov_angle:
		return _has_line_of_sight()

	if distance <= back_range and angle >= back_angle:
		return _has_line_of_sight()

	return false

func _has_line_of_sight() -> bool:
	if not player:
		return false
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, 0.5, 0.0)
	var target := player.global_position + Vector3(0.0, 0.8, 0.0)
	var query  := PhysicsRayQueryParameters3D.create(origin, target)
	query.exclude = [get_parent().get_rid()]
	var result := space.intersect_ray(query)
	if result.is_empty():
		return false
	return result["collider"].is_in_group("player")

# Dipanggil saat ghost terlalu sering kehilangan player (adaptasi dari FollowingAbility)
func expand_peripheral(amount: float = 0.5) -> void:
	back_range += amount
