extends Node

signal state_changed

const MAX_LIVES: int = 3
const MAX_ENERGY: int = 100
const ENERGY_CELL_RESTORE: int = 50

var lives: int = MAX_LIVES
var energy: int = MAX_ENERGY
var score: int = 0
var current_stage: String = "stage1"
var stage_started_at_msec: int = 0
var unlocked_stages: Dictionary = {"stage1": true, "stage2": true, "stage3": true}
var last_stage_result: Dictionary = {}

var inventory: Dictionary = {
	"copper_wire": 0,
	"alloy_parts": 0,
	"static_patch": 0,
	"energy_cell": 0,
	"medkit": 0,
	"compatible_fuse": 0
}

var tools: Dictionary = {
	"insulation_gloves": false,
	"diagnostic_scanner": false
}


func reset_campaign() -> void:
	lives = MAX_LIVES
	energy = MAX_ENERGY
	score = 0
	current_stage = "stage1"
	stage_started_at_msec = 0
	unlocked_stages = {"stage1": true, "stage2": true, "stage3": true}
	last_stage_result.clear()
	for key in inventory.keys():
		inventory[key] = 0
	for key in tools.keys():
		tools[key] = false
	state_changed.emit()


func prepare_level_select(stage_id: String) -> void:
	# Level Select launches a stage as a standalone test/play session.
	# Keep unlock flags untouched, but provide the minimum prerequisites that
	# would normally have been carried over from earlier stages.
	lives = MAX_LIVES
	energy = MAX_ENERGY
	score = 0
	current_stage = stage_id
	stage_started_at_msec = 0
	last_stage_result.clear()
	for key in inventory.keys():
		inventory[key] = 0
	for key in tools.keys():
		tools[key] = false

	match stage_id:
		"stage2":
			# Stage 2 spawns two more Copper Wire and Alloy Parts in the map.
			# This starter pair lets a direct Stage 2 run craft Insulation Gloves
			# before entering the electric hazard route.
			inventory["copper_wire"] = 1
			inventory["alloy_parts"] = 1
		"stage3":
			# These two tools are the progression prerequisites carried from Stage 2.
			tools["insulation_gloves"] = true
			tools["diagnostic_scanner"] = true
		"stage1":
			pass

	state_changed.emit()


func start_stage(stage_id: String) -> void:
	current_stage = stage_id
	score = 0
	stage_started_at_msec = Time.get_ticks_msec()
	state_changed.emit()


func get_elapsed_seconds() -> float:
	if stage_started_at_msec <= 0:
		return 0.0
	return maxf(0.0, float(Time.get_ticks_msec() - stage_started_at_msec) / 1000.0)


func set_lives(value: int) -> void:
	lives = clampi(value, 0, MAX_LIVES)
	state_changed.emit()


func add_score(points: int) -> void:
	if points == 0:
		return
	score = clampi(score + points, 0, 1000)
	state_changed.emit()


func add_item(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	if not inventory.has(item_id):
		inventory[item_id] = 0
	inventory[item_id] = int(inventory[item_id]) + amount
	state_changed.emit()


func has_item(item_id: String, amount: int = 1) -> bool:
	return int(inventory.get(item_id, 0)) >= amount


func spend_item(item_id: String, amount: int = 1) -> bool:
	if not has_item(item_id, amount):
		return false
	inventory[item_id] = int(inventory[item_id]) - amount
	state_changed.emit()
	return true


func spend_energy(amount: int) -> bool:
	if amount < 0 or energy < amount:
		return false
	energy = maxi(energy - amount, 0)
	state_changed.emit()
	return true


func use_energy_cell() -> bool:
	if energy >= MAX_ENERGY or not has_item("energy_cell"):
		return false
	inventory["energy_cell"] = int(inventory["energy_cell"]) - 1
	energy = mini(energy + ENERGY_CELL_RESTORE, MAX_ENERGY)
	state_changed.emit()
	return true


func use_medkit() -> bool:
	if lives >= MAX_LIVES or not has_item("medkit"):
		return false
	inventory["medkit"] = int(inventory["medkit"]) - 1
	set_lives(lives + 1)
	return true


func has_tool(tool_id: String) -> bool:
	return bool(tools.get(tool_id, false))


func craft_item(item_id: String) -> bool:
	if item_id == "medkit":
		if not spend_item("static_patch", 1):
			return false
		add_item("medkit", 1)
		return true

	if has_tool(item_id):
		return false

	var recipe: Dictionary = {}
	match item_id:
		"insulation_gloves":
			recipe = {"copper_wire": 2, "alloy_parts": 1}
		"diagnostic_scanner":
			recipe = {"copper_wire": 1, "alloy_parts": 2}
		_:
			return false

	for material_key in recipe.keys():
		var material_to_check: String = str(material_key)
		if not has_item(material_to_check, int(recipe[material_to_check])):
			return false
	for material_key in recipe.keys():
		var material_to_consume: String = str(material_key)
		inventory[material_to_consume] = int(inventory[material_to_consume]) - int(recipe[material_to_consume])
	tools[item_id] = true
	state_changed.emit()
	return true


func calculate_stage_result(total_pickups: int, collected_pickups: int, elapsed_seconds: float) -> Dictionary:
	var mission_points: int = 400
	var survival_points: int = 0
	match lives:
		3:
			survival_points = 200
		2:
			survival_points = 125
		1:
			survival_points = 50
		_:
			survival_points = 0

	var time_points: int = 50
	if elapsed_seconds <= 420.0:
		time_points = 200
	elif elapsed_seconds <= 510.0:
		time_points = 150
	elif elapsed_seconds <= 600.0:
		time_points = 100

	var exploration_points: int = 0
	if total_pickups > 0:
		exploration_points = int(round(200.0 * clampf(float(collected_pickups) / float(total_pickups), 0.0, 1.0)))

	score = mission_points + survival_points + time_points + exploration_points
	var rank: String = "D"
	if score >= 900:
		rank = "S"
	elif score >= 800:
		rank = "A"
	elif score >= 700:
		rank = "B"
	elif score >= 600:
		rank = "C"

	last_stage_result = {
		"mission": mission_points,
		"survival": survival_points,
		"time": time_points,
		"exploration": exploration_points,
		"total": score,
		"rank": rank,
		"elapsed": elapsed_seconds,
		"pickups": collected_pickups,
		"total_pickups": total_pickups
	}
	state_changed.emit()
	return last_stage_result.duplicate(true)
