extends Node

var relics: Array = []
var relics_by_id: Dictionary = {}
var upgrades: Array = []
var upgrades_by_id: Dictionary = {}
var weapons: Array = []
var weapons_by_id: Dictionary = {}
var affixes: Array = []
var affixes_by_id: Dictionary = {}
var enemies: Dictionary = {}
var rooms: Array = []
var rooms_by_id: Dictionary = {}
var is_loaded: bool = false


func _ready() -> void:
	load_all()


func load_all() -> void:
	relics.clear()
	relics_by_id.clear()
	upgrades.clear()
	upgrades_by_id.clear()
	weapons.clear()
	weapons_by_id.clear()
	affixes.clear()
	affixes_by_id.clear()
	enemies.clear()
	rooms.clear()
	rooms_by_id.clear()

	var relics_data := _read_json("res://data/relics.json")
	if relics_data.has("relics") and relics_data["relics"] is Array:
		relics = relics_data["relics"]
		for r in relics:
			if r is Dictionary and r.has("id"):
				relics_by_id[String(r["id"])] = r

	var upgrades_data := _read_json("res://data/upgrades.json")
	if upgrades_data.has("upgrades") and upgrades_data["upgrades"] is Array:
		upgrades = upgrades_data["upgrades"]
		for u in upgrades:
			if u is Dictionary and u.has("id"):
				upgrades_by_id[String(u["id"])] = u

	var weapons_data := _read_json("res://data/weapons.json")
	if weapons_data.has("weapons") and weapons_data["weapons"] is Array:
		weapons = weapons_data["weapons"]
		for w in weapons:
			if w is Dictionary and w.has("id"):
				weapons_by_id[String(w["id"])] = w

	var affixes_data := _read_json("res://data/affixes.json")
	if affixes_data.has("affixes") and affixes_data["affixes"] is Array:
		affixes = affixes_data["affixes"]
		for a in affixes:
			if a is Dictionary and a.has("id"):
				affixes_by_id[String(a["id"])] = a

	var enemies_data := _read_json("res://data/enemies.json")
	if enemies_data.has("enemies") and enemies_data["enemies"] is Dictionary:
		enemies = enemies_data["enemies"]

	var rooms_data := _read_json("res://data/rooms.json")
	if rooms_data.has("rooms") and rooms_data["rooms"] is Array:
		rooms = rooms_data["rooms"]
		for room in rooms:
			if room is Dictionary and room.has("id"):
				rooms_by_id[String(room["id"])] = room

	is_loaded = (
		not relics.is_empty()
		and not upgrades.is_empty()
		and not weapons.is_empty()
		and not affixes.is_empty()
		and not enemies.is_empty()
		and not rooms.is_empty()
	)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataLoader: missing file " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DataLoader: cannot open " + path)
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("DataLoader: invalid JSON root in " + path)
	return {}


func get_relic(id: String) -> Dictionary:
	return relics_by_id.get(id, {})


func get_upgrade(id: String) -> Dictionary:
	return upgrades_by_id.get(id, {})


func get_weapon(id: String) -> Dictionary:
	return weapons_by_id.get(id, {})


func get_affix(id: String) -> Dictionary:
	return affixes_by_id.get(id, {})


func get_enemy(id: String) -> Dictionary:
	return enemies.get(id, {})


func get_room(id: String) -> Dictionary:
	return rooms_by_id.get(id, {})


func get_rooms_by_type(room_type: String) -> Array:
	var result: Array = []
	for room in rooms:
		if room is Dictionary and String(room.get("type", "")) == room_type:
			result.append(room)
	return result


func get_rooms_by_biome_and_type(biome: String, room_type: String) -> Array:
	var result: Array = []
	for room in rooms:
		if room is Dictionary and String(room.get("biome", "glimmerwood")) == biome and String(room.get("type", "")) == room_type:
			result.append(room)
	return result
