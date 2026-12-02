extends TestCase
## Pure AI building blocks: factions, memory, emotions, utility selection.

const VET := preload("res://resources/npc/dorrak_militia_veteran.tres")
const RECRUIT := preload("res://resources/npc/dorrak_militia_recruit.tres")


class FixedBehavior extends NpcBehavior:
	var value := 0.0
	func _init(n: String, v: float) -> void:
		name = n
		value = v
	func score(_npc: NpcAgent, _now: float) -> float:
		return value


func test_faction_table() -> void:
	var F := Factions.Id
	assert_true(Factions.is_hostile(F.HORIZON, F.DORRAK))
	assert_true(Factions.is_hostile(F.DORRAK, F.HORIZON))
	assert_false(Factions.is_hostile(F.HORIZON, F.SABLE))
	assert_false(Factions.is_hostile(F.DORRAK, F.CIVILIAN))
	assert_eq(Factions.relation(F.DORRAK, F.DORRAK), Factions.Relation.ALLIED)
	for a in Factions.TABLE:
		for b in Factions.TABLE:
			assert_eq(Factions.relation(a, b), Factions.relation(b, a), "symmetric %d/%d" % [a, b])


func test_memory_merges_and_decays() -> void:
	var m := NpcMemory.new()
	var src := Node3D.new()
	var s1 := Stimulus.make(Stimulus.Kind.DAMAGE, Vector3(10, 0, 0), 0.7)
	s1.source = weakref(src)
	s1.source_faction = Factions.Id.HORIZON
	m.remember(s1, 0.0, Factions.Id.DORRAK)
	var s2 := Stimulus.make(Stimulus.Kind.RADIO, Vector3(12, 0, 0), 0.4)
	s2.source = weakref(src)
	s2.source_faction = Factions.Id.HORIZON
	var c := m.remember(s2, 1.0, Factions.Id.DORRAK)
	assert_eq(m.contacts.size(), 1, "same source merges")
	assert_true(c.position.is_equal_approx(Vector3(12, 0, 0)), "position updates")
	assert_almost(c.certainty, 0.7, 0.0001, "certainty keeps the max")
	assert_true(c.hostile)
	m.decay(100.0)
	assert_eq(m.contacts.size(), 0, "forgotten after a long time")
	src.free()


func test_memory_best_threat_prefers_certain() -> void:
	var m := NpcMemory.new()
	m.remember(Stimulus.make(Stimulus.Kind.SOUND, Vector3(5, 0, 0), 0.3), 0.0, Factions.Id.DORRAK)
	m.remember(Stimulus.make(Stimulus.Kind.DAMAGE, Vector3(60, 0, 0), 0.9), 0.0, Factions.Id.DORRAK)
	var t := m.best_threat(0.0, Vector3.ZERO)
	assert_almost(t.position.x, 60.0, 0.001)


func test_memory_ignores_non_hostile_for_threats() -> void:
	var m := NpcMemory.new()
	var s := Stimulus.make(Stimulus.Kind.SOUND, Vector3(5, 0, 0), 0.9)
	s.source_faction = Factions.Id.CIVILIAN
	m.remember(s, 0.0, Factions.Id.DORRAK)
	assert_eq(m.contacts.size(), 1)
	assert_true(m.best_threat(0.0, Vector3.ZERO) == null)


func test_emotions_follow_personality() -> void:
	var vet := EmotionalState.new()
	vet.setup(VET)
	var rec := EmotionalState.new()
	rec.setup(RECRUIT)
	assert_gt(vet.morale, rec.morale, "disciplined start steadier")
	var vet_before := vet.morale
	var rec_before := rec.morale
	vet.on_ally_down(VET)
	rec.on_ally_down(RECRUIT)
	assert_gt(rec_before - rec.morale, 0.0)
	assert_lt(vet_before - vet.morale, (rec_before - rec.morale) * 1.2)
	vet.on_damaged(40.0, VET)
	rec.on_damaged(40.0, RECRUIT)
	assert_gt(rec.stress, vet.stress, "recruit stresses more")
	var s := rec.stress
	rec.tick(5.0, false)
	assert_lt(rec.stress, s, "stress fades when safe")


func test_brain_picks_best_with_hysteresis() -> void:
	var brain := UtilityBrain.new()
	var a := FixedBehavior.new("A", 0.5)
	var b := FixedBehavior.new("B", 0.55)
	brain.add(a)
	brain.add(b)
	var first := brain.evaluate(null, 0.0)
	assert_eq(first.name, "B")
	brain.switch_to(null, first)
	a.value = 0.6
	assert_eq(brain.evaluate(null, 0.0).name, "B", "small advantage does not flip")
	a.value = 0.8
	assert_eq(brain.evaluate(null, 0.0).name, "A", "clear advantage flips")
	assert_almost(brain.last_scores["A"], 0.8)


func test_identities_load_and_differ() -> void:
	var dir := "res://resources/npc"
	var count := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			var id := load(dir.path_join(f)) as NpcIdentity
			assert_true(id != null, f)
			if id.role != NpcIdentity.Role.CIVILIAN:
				assert_true(id.weapon != null, f + " has weapon")
			count += 1
	assert_eq(count, 15)
	assert_lt(VET.reaction_time(), RECRUIT.reaction_time())
	assert_lt(VET.aim_error_deg(), RECRUIT.aim_error_deg())
	var ivek := load("res://resources/npc/horizon_ivek.tres") as NpcIdentity
	assert_eq(ivek.faction, Factions.Id.HORIZON)
	assert_gt(ivek.relationship_with("horizon_okafor"), 0.0)


func test_memory_keeps_sharp_fix_over_vague_cue() -> void:
	var m := NpcMemory.new()
	var src := Node.new()
	var seen := Stimulus.make(Stimulus.Kind.SIGHT, Vector3(10, 0, 0), 1.0, src)
	m.remember(seen, 0.0, Factions.Id.DORRAK)
	var heard := Stimulus.make(Stimulus.Kind.SOUND, Vector3(14, 0, 3), 0.3, src)
	var c := m.remember(heard, 0.5, Factions.Id.DORRAK)
	assert_eq(c.position, Vector3(10, 0, 0), "fresh sighting kept")
	c = m.remember(heard, 3.0, Factions.Id.DORRAK)
	assert_eq(c.position, Vector3(14, 0, 3), "old sighting replaced by newer cue")
	src.free()
