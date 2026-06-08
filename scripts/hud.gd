extends CanvasLayer

@onready var menace_bar:       ProgressBar = $MenaceBar
@onready var phase_label:      Label       = $PhaseLabel
@onready var inventory_label:  Label       = $InventoryLabel
@onready var state_label:      Label       = $GhostStateLabel

const PHASE_NAMES := {
	0: "CALM",
	1: "TENSE",
	2: "DANGER",
	3: "RELEASE!"
}

const PHASE_COLORS := {
	0: Color(0.2, 0.8, 0.2),
	1: Color(0.9, 0.8, 0.1),
	2: Color(0.9, 0.3, 0.1),
	3: Color(0.5, 0.1, 0.8)
}

func _ready() -> void:
	DirectorAI.menace_changed.connect(_on_menace_changed)

func _process(_delta: float) -> void:
	_update_inventory()
	_update_ghost_state()

func _on_menace_changed(value: float) -> void:
	menace_bar.value = value
	var phase: int = DirectorAI.current_phase
	phase_label.text = PHASE_NAMES.get(phase, "")
	phase_label.modulate = PHASE_COLORS.get(phase, Color.WHITE)

func _update_inventory() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	var inv: Dictionary = player.get_inventory()
	var na_str: String = "[Na]" if inv.get("na", false) else "[ ]"
	var cl_str: String = "[Cl]" if inv.get("cl", false) else "[ ]"
	inventory_label.text = "Na:%s  Cl:%s" % [na_str, cl_str]

func _update_ghost_state() -> void:
	var ghost = get_tree().get_first_node_in_group("ghost")
	if not ghost:
		return
	var state_names := ["PATROL", "INVESTIGATE", "CHASE", "SEARCH", "RETREAT"]
	state_label.text = "Ghost: %s" % state_names[ghost.state]
