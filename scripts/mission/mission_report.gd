class_name MissionReport
extends RefCounted
## After-action report: what happened, reproducible by its seed.

var mission_id := ""
var title := ""
var seed_value := 0
var success := false
var failure_reason := ""
var duration := 0.0
var objectives: Array[Dictionary] = []
var enemies_killed := 0
var squad_losses := 0
var civilians_killed := 0
var shots_fired := 0
var detected := false
## Squad member id -> "ok", "wounded" or "dead" (filed at the base, M8).
var squad_status := {}
var conditions := ""


static func from_state(state: MissionState, used_seed: int, elapsed: float) -> MissionReport:
	var r := MissionReport.new()
	r.mission_id = state.mission.id
	r.title = state.mission.title
	r.seed_value = used_seed
	r.success = state.result == MissionState.Result.SUCCESS
	r.failure_reason = state.failure_reason
	r.duration = elapsed
	for o in state.mission.objectives:
		if not state.revealed[o.id] and state.status[o.id] != MissionState.Status.DONE:
			continue
		r.objectives.append({"id": o.id, "text": o.text, "primary": o.primary,
			"status": MissionState.Status.keys()[state.status[o.id]]})
	return r


func to_text() -> String:
	var lines: PackedStringArray = []
	lines.append("%s — %s" % [title, "MISIÓN CUMPLIDA" if success else "MISIÓN FALLIDA"])
	if not success and failure_reason != "":
		lines.append("Motivo: " + failure_reason)
	lines.append("Duración: %d:%02d · Semilla: %d" % [int(duration) / 60, int(duration) % 60, seed_value])
	if conditions != "":
		lines.append("Condiciones: " + conditions)
	lines.append("")
	for o in objectives:
		var mark: String = {"DONE": "✔", "FAILED": "✘"}.get(o.status, "·")
		lines.append("%s %s%s" % [mark, o.text, "" if o.primary else " (secundario)"])
	lines.append("")
	lines.append("Enemigos abatidos: %d · Bajas propias: %d · Civiles muertos: %d · Disparos: %d%s" % [
		enemies_killed, squad_losses, civilians_killed, shots_fired, " · Detectados" if detected else ""])
	return "\n".join(lines)


func to_dict() -> Dictionary:
	return {"mission": mission_id, "seed": seed_value, "success": success, "failure_reason": failure_reason,
		"duration": snappedf(duration, 0.1), "objectives": objectives, "enemies_killed": enemies_killed,
		"squad_losses": squad_losses, "civilians_killed": civilians_killed, "shots_fired": shots_fired, "detected": detected,
		"squad_status": squad_status, "conditions": conditions}
