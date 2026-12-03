class_name ObjectiveData
extends Resource
## One mission objective. Targets are map anchors referenced by name, so the
## same mission works on any map that provides them (ADR-0008).

enum Kind { REACH, ELIMINATE, INTERACT, DEFEND_FOR, SURVIVE_FOR, AVOID_DETECTION }

@export var id := ""
@export_multiline var text := ""
@export var kind: Kind = Kind.REACH
## REACH / DEFEND_FOR: zone centre. ELIMINATE: node whose NPC descendants
## (plus mission spawns tagged with [member spawn_tag]) must die.
## INTERACT: where the mission object is placed.
@export var anchor := ""
@export var radius := 4.0
## DEFEND_FOR / SURVIVE_FOR: seconds to hold out.
@export var duration := 60.0
## ELIMINATE: also count NPCs spawned by groups with this tag.
@export var spawn_tag := ""
## INTERACT: what the object is called in the prompt ("maletín").
@export var object_name := "objeto"
## AVOID_DETECTION: succeeds when this objective completes undetected.
@export var until_objective := ""
@export var primary := true
@export var hidden := false
## Ids that must be completed before this one becomes active.
@export var depends_on: PackedStringArray = []
