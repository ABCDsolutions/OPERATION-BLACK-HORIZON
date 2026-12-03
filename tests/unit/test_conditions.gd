extends TestCase
## Time of day and weather (M9): light, visibility, hearing, seeded choice,
## and how they enter the perception model.


func test_daylight_follows_the_clock() -> void:
	var noon := Conditions.make(12.0, Conditions.Weather.CLEAR)
	var dawn := Conditions.make(6.0, Conditions.Weather.CLEAR)
	var night := Conditions.make(0.0, Conditions.Weather.CLEAR)
	assert_almost(noon.daylight(), 1.0, 0.01)
	assert_almost(night.daylight(), 0.0, 0.01)
	assert_gt(dawn.daylight(), 0.1, "twilight at dawn")
	assert_lt(dawn.daylight(), 0.9)
	assert_true(night.is_night())
	assert_false(noon.is_night())
	assert_almost(night.light_level(), Conditions.NIGHT_LIGHT, 0.01)
	assert_eq(Conditions.make(25.5, Conditions.Weather.CLEAR).time_text(), "01:30", "wraps around midnight")
	assert_eq(Conditions.make(18.0, Conditions.Weather.RAIN).describe(), "Atardecer 18:00 · Lluvia")


func test_weather_effects() -> void:
	var clear := Conditions.make(12.0, Conditions.Weather.CLEAR)
	var rain := Conditions.make(12.0, Conditions.Weather.RAIN)
	var fog := Conditions.make(12.0, Conditions.Weather.FOG)
	assert_lt(rain.light_level(), clear.light_level(), "rain darkens")
	assert_eq(rain.hearing_factor(), 0.6, "rain masks footsteps")
	assert_eq(clear.hearing_factor(), 1.0)
	assert_lt(fog.visibility_m(), 100.0, "fog limits sight")
	assert_gt(fog.fog_density(), clear.fog_density() * 5.0)
	assert_lt(Conditions.make(0.0, Conditions.Weather.CLEAR).sun_energy(), 0.2, "moonlight")


func test_seeded_pick() -> void:
	var hours := PackedFloat32Array([5.5, 10.0, 23.0])
	var weathers := PackedInt32Array([0, 2, 3])
	var a := RandomNumberGenerator.new()
	a.seed = 42
	var b := RandomNumberGenerator.new()
	b.seed = 42
	var ca := Conditions.pick(a, hours, weathers)
	var cb := Conditions.pick(b, hours, weathers)
	assert_eq(ca.describe(), cb.describe(), "same seed, same conditions")
	var seen := {}
	for s in 30:
		var r := RandomNumberGenerator.new()
		r.seed = s
		seen[Conditions.pick(r, hours, weathers).describe()] = true
	assert_gt(seen.size(), 4, "seeds vary the conditions")


func test_perception_with_light() -> void:
	var p := PerceptionConfig.new()
	var day := p.sight_gain(30.0, 0.0, 1.8, 1.5, false, 0.5, 1.0)
	var night := p.sight_gain(30.0, 0.0, 1.8, 1.5, false, 0.5, Conditions.NIGHT_LIGHT,
		p.effective_range(Conditions.NIGHT_LIGHT, 600.0))
	assert_gt(day, night * 3.0, "much slower to spot at night")
	assert_gt(night, 0.0, "but not blind at 30 m")
	assert_lt(p.effective_range(Conditions.NIGHT_LIGHT, 600.0), 50.0, "short sight range at night")
	assert_eq(p.effective_range(1.0, 80.0), 80.0, "fog caps the range")
	assert_eq(p.sight_gain(90.0, 0.0, 1.8, 1.5, false, 0.5, 1.0, 80.0), 0.0, "nothing beyond the fog")
