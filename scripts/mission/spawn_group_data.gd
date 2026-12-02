class_name SpawnGroupData
extends Resource
## NPCs the mission places at run time. Points are the Marker3D children of
## [member anchor]; which points and identities are used depends on the seed.

@export var tag := ""
@export var anchor := ""
@export var identities: Array[NpcIdentity] = []
@export var count_min := 1
@export var count_max := 1
## Spawn when the mission starts (otherwise an event spawns it).
@export var at_start := false
## Optional anchor whose Marker3D children form a patrol route.
@export var patrol_anchor := ""
## Spawned NPCs head to this anchor (e.g. reinforcements answering an alarm).
@export var rally_anchor := ""
