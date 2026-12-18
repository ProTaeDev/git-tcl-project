class_name FieldMapData
extends RefCounted
## Pure 2D Field Map geometry & metadata for the Phase B Exploration Playground.
## Decoupled from rendering so collision, hazards, stepping stones, and safe-margin checks
## can be tested deterministically without visuals.

var map_id: String = "moonlit_clearing"
var title: String = "Moonlit Clearing — Phase B Exploration Playground"
var world_bounds: Rect2 = Rect2(0, 0, 1440, 960)
var spawn_position: Vector2 = Vector2(640, 490)

## Array of { "id": String, "kind": "pit"|"water", "rect": Rect2 }
var hazards: Array[Dictionary] = []

## Safe surfaces placed on top of hazards (bridges, stepping stones, pier, boat deck).
## Array of { "id": String, "kind": "stone"|"wood"|"boat", "rect": Rect2 }
var safe_surfaces: Array[Dictionary] = []

## Solid or jumpable obstacles.
## height <= 0.0 means tall/un-jumpable wall; height > 0.0 means jumpable when z_height >= height.
## Array of { "id": String, "style": "pillar"|"hedge"|"crate", "rect": Rect2, "height": float }
var obstacles: Array[Dictionary] = []

## Interactable signposts / plaques for Phase B Interact testing.
## Array of { "id": String, "title": String, "message": String, "pos": Vector2, "radius": float }
var interactables: Array[Dictionary] = []

## Decorative floor paths & zone labels (visual hints only).
var paths: Array[Rect2] = []
var zone_labels: Array[Dictionary] = []


static func create_phase_b_playground() -> FieldMapData:
	var m := FieldMapData.new()

	# Stone paths radiating from the central plaza
	m.paths = [
		Rect2(560, 420, 160, 150),  # Central plaza
		Rect2(605, 290, 70, 140),   # North path to chasm
		Rect2(710, 465, 260, 60),   # East path to pier & boat
		Rect2(360, 465, 210, 60),   # West path to jump obstacle yard
		Rect2(200, 740, 920, 76),   # South Sprint & Stamina runway
		Rect2(605, 560, 70, 190),   # Connector down to south runway
	]

	# 1. NORTH ZONE — Chasm Pit + Stepping Stones (flush launch stone + clear jump gaps)
	m.hazards.append({"id": "north_chasm", "kind": "pit", "rect": Rect2(310, 90, 660, 195)})
	# Safe ledge north of chasm (reward lookout)
	m.safe_surfaces.append({"id": "north_lookout", "kind": "stone", "rect": Rect2(440, 36, 400, 62)})
	# Stepping stones across the chasm (step_1 connects flush with south path; clear jump gaps between stones)
	m.safe_surfaces.append({"id": "step_1", "kind": "stone", "rect": Rect2(595, 224, 90, 68)})
	m.safe_surfaces.append({"id": "step_2", "kind": "stone", "rect": Rect2(465, 160, 86, 52)})
	m.safe_surfaces.append({"id": "step_3", "kind": "stone", "rect": Rect2(596, 126, 88, 50)})
	m.safe_surfaces.append({"id": "step_4_sprint", "kind": "stone", "rect": Rect2(768, 148, 92, 56)})

	# 2. EAST ZONE — Deep River (No Free Swimming) + Wooden Pier connected flush to Boat Deck
	m.hazards.append({"id": "east_river", "kind": "water", "rect": Rect2(1010, 80, 390, 800)})
	m.safe_surfaces.append({"id": "wooden_pier", "kind": "wood", "rect": Rect2(965, 455, 195, 78)})
	m.safe_surfaces.append({"id": "boat_deck", "kind": "boat", "rect": Rect2(1155, 438, 128, 112)})
	# Small eastern island reachable via Jump from boat!
	m.safe_surfaces.append({"id": "east_islet", "kind": "stone", "rect": Rect2(1168, 276, 118, 86)})

	# 3. WEST ZONE — Solid Ruin Pillars & Jumpable Low Hedges (height = 24)
	m.obstacles.append({"id": "pillar_nw", "style": "pillar", "rect": Rect2(200, 340, 48, 48), "height": 0.0})
	m.obstacles.append({"id": "pillar_sw", "style": "pillar", "rect": Rect2(200, 580, 48, 48), "height": 0.0})
	m.obstacles.append({"id": "hedge_1", "style": "hedge", "rect": Rect2(320, 370, 36, 220), "height": 24.0})
	m.obstacles.append({"id": "hedge_2", "style": "hedge", "rect": Rect2(140, 440, 120, 34), "height": 24.0})
	# Small test pit in west yard
	m.hazards.append({"id": "west_pit", "kind": "pit", "rect": Rect2(70, 390, 58, 130)})

	# 4. Interactable Signposts
	m.interactables.append({
		"id": "sign_welcome",
		"title": "Moonlit Clearing Signpost",
		"message": "Phase B Playground: Move [WASD/Arrows], Sprint [Shift], Jump [Space], Switch Leader [Q/E or 1-8]. Fall into pits or water to test Moonlight Rescue!",
		"pos": Vector2(640, 430),
		"radius": 52.0,
	})
	m.interactables.append({
		"id": "sign_chasm",
		"title": "North Chasm Warning",
		"message": "Jump across the stepping stones! Try normal Jump vs Sprint-Jump to reach the eastern stone. Falling triggers Moonlight Rescue (no Game Over).",
		"pos": Vector2(560, 305),
		"radius": 48.0,
	})
	m.interactables.append({
		"id": "sign_pier",
		"title": "River Pier & Boat",
		"message": "No Free Swimming: Cross onto the moored boat deck, or try jumping off the boat into the river to test Water Moonlight Rescue.",
		"pos": Vector2(950, 430),
		"radius": 48.0,
	})
	m.interactables.append({
		"id": "sign_west",
		"title": "Obstacle & Jump Yard",
		"message": "Stone pillars are solid walls (cannot jump over). Low green hedges (height 24) can be vaulted cleanly with Space!",
		"pos": Vector2(390, 430),
		"radius": 48.0,
	})
	m.interactables.append({
		"id": "sign_lookout",
		"title": "Moonlight Lookout",
		"message": "You made it across the chasm! Future Phase D chests, sparkling points, and character-specific secrets will live in areas like this.",
		"pos": Vector2(640, 68),
		"radius": 48.0,
	})

	# Subtle zone captions drawn on the field
	m.zone_labels = [
		{"text": "NORTH CHASM — JUMP & STEPPING STONES", "pos": Vector2(316, 304)},
		{"text": "WEST YARD — LOW HEDGES (JUMP) & PILLARS", "pos": Vector2(115, 322)},
		{"text": "EAST RIVER — PIER & BOAT (NO SWIMMING)", "pos": Vector2(1025, 418)},
		{"text": "SOUTH RUNWAY — WALK / SPRINT & STAMINA TEST", "pos": Vector2(475, 725)},
	]

	return m


## Returns "" if safe, or "pit" / "water" if the ground point is a hazard.
func get_hazard_at(pos: Vector2) -> String:
	# Safe bridges, stepping stones, pier, and boat deck override underlying hazards.
	for surf in safe_surfaces:
		if (surf["rect"] as Rect2).has_point(pos):
			return ""

	for hz in hazards:
		if (hz["rect"] as Rect2).has_point(pos):
			return String(hz["kind"])

	return ""


## Footprint-aware hazard check (ledge forgiveness):
## Hero only falls if BOTH their center AND their entire foot support perimeter are over a hazard.
## Prevents unfair falls on tiny cracks or stepping-stone rims!
func get_hazard_for_footprint(pos: Vector2, foot_radius: float) -> String:
	var center_hz := get_hazard_at(pos)
	if center_hz == "":
		return ""
	if foot_radius <= 0.0:
		return center_hz

	var diag := foot_radius * 0.7071
	var foot_points: Array[Vector2] = [
		pos + Vector2(foot_radius, 0.0),
		pos + Vector2(-foot_radius, 0.0),
		pos + Vector2(0.0, foot_radius),
		pos + Vector2(0.0, -foot_radius),
		pos + Vector2(diag, diag),
		pos + Vector2(-diag, diag),
		pos + Vector2(diag, -diag),
		pos + Vector2(-diag, -diag),
	]
	for pt in foot_points:
		if get_hazard_at(pt) == "":
			return ""

	return center_hz


## Checks that a point and its surrounding safety margin (cardinal + diagonal probes)
## are completely free of hazards and tall obstacles before recording Last Safe Position.
func is_position_strictly_safe(pos: Vector2, margin: float) -> bool:
	if not world_bounds.grow(-margin).has_point(pos):
		return false

	var probes: Array[Vector2] = [
		pos,
		pos + Vector2(margin, 0),
		pos + Vector2(-margin, 0),
		pos + Vector2(0, margin),
		pos + Vector2(0, -margin),
		pos + Vector2(margin * 0.7, margin * 0.7),
		pos + Vector2(-margin * 0.7, margin * 0.7),
		pos + Vector2(margin * 0.7, -margin * 0.7),
		pos + Vector2(-margin * 0.7, -margin * 0.7),
	]

	for pt in probes:
		if get_hazard_at(pt) != "":
			return false
		for obs in obstacles:
			if (obs["rect"] as Rect2).has_point(pt):
				return false

	return true


func get_nearest_interactable(pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := 999999.0
	for item in interactables:
		var p: Vector2 = item["pos"]
		var r: float = float(item["radius"])
		var d := pos.distance_to(p)
		if d <= r and d < best_dist:
			best_dist = d
			best = item
	return best
