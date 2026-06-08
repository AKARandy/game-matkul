extends Node

signal menace_changed(value: float)
signal ghost_retreat
signal ghost_resume

enum Phase { CALM, TENSE, DANGER, RELEASE }

var menace: float = 0.0
var current_phase: Phase = Phase.CALM
var _in_release: bool = false

func add_menace(amount: float) -> void:
	if _in_release:
		return
	menace = clampf(menace + amount, 0.0, 150.0)
	_update_phase()
	emit_signal("menace_changed", menace)

func _update_phase() -> void:
	if menace > 100.0 and not _in_release:
		current_phase = Phase.RELEASE
		_in_release = true
		emit_signal("ghost_retreat")
		_trigger_release()
	elif menace >= 70.0 and current_phase != Phase.RELEASE:
		current_phase = Phase.DANGER
	elif menace >= 30.0 and current_phase != Phase.RELEASE:
		current_phase = Phase.TENSE
	elif menace < 30.0 and current_phase != Phase.RELEASE:
		current_phase = Phase.CALM

func _trigger_release() -> void:
	await get_tree().create_timer(6.0).timeout
	menace = 60.0
	_in_release = false
	current_phase = Phase.DANGER
	emit_signal("menace_changed", menace)
	emit_signal("ghost_resume")
