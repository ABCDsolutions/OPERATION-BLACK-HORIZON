class_name MissionEventData
extends Resource
## "When X happens, do Y". Triggers: "start", "done:<objective id>",
## "time:<seconds>". Actions are optional and combine.

@export var trigger := "start"
## Radio/HUD message ("Halcón: ...").
@export_multiline var message := ""
## Hidden objective to reveal.
@export var reveal_objective := ""
## Tag of a spawn group to spawn now.
@export var spawn_group := ""
