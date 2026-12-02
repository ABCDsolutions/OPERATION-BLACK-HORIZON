class_name MissionEventData
extends Resource
## "When X happens, do Y". Triggers: "start", "done:<objective id>",
## "time:<seconds>". Actions are optional and combine. [member chance] and
## [member time_jitter] make an event a seeded variation (M9).

@export var trigger := "start"
## Radio/HUD message ("Halcón: ...").
@export_multiline var message := ""
## Hidden objective to reveal.
@export var reveal_objective := ""
## Tag of a spawn group to spawn now.
@export var spawn_group := ""
## Changes the weather ([enum Conditions.Weather]); -1 = no change.
@export var set_weather := -1
## Probability (0..1) that this event happens at all in a run.
@export_range(0.0, 1.0) var chance := 1.0
## "time:" events fire up to this many seconds later, by seed.
@export var time_jitter := 0.0
