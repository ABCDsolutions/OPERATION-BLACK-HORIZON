class_name CharacterModels
extends Resource
## Which rigged character model (art pipeline glb) represents each faction.

@export var horizon: PackedScene
@export var dorrak: PackedScene
@export var sable: PackedScene
@export var civilian: PackedScene


func for_faction(faction: int) -> PackedScene:
	match faction:
		Factions.Id.HORIZON:
			return horizon
		Factions.Id.DORRAK:
			return dorrak
		Factions.Id.SABLE:
			return sable if sable else dorrak
		_:
			return civilian
