class_name ScenarioData
extends Resource
## Configuration for a playable battle scenario in the Combat Sandbox.

@export var id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
@export var enemy_ids: Array[String] = []
@export var is_sandbox: bool = false
@export var background_tint: Color = Color(0.08, 0.10, 0.18)
