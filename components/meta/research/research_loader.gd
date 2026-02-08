class_name ResearchLoader
extends RefCounted

const RESEARCH_PATH := "res://components/meta/research/"
const ITEMS_PATH := "res://components/meta/research/items/"

static var _cache: Dictionary = {}
static var _cache_valid: bool = false


static func load_tree() -> Dictionary:
	if _cache_valid:
		return _cache

	var result := {
		"items": {},
		"branches": {},
		"branch_order": [],
		"branch_names": {},
	}

	var branches_data := _load_json(RESEARCH_PATH + "branches.json")
	if branches_data.is_empty():
		push_error("ResearchLoader: Failed to load branches.json")
		return result

	result["branch_order"] = branches_data.get("display_order", [])
	result["branch_names"] = branches_data.get("display_names", {})

	for branch_id: String in result["branch_order"]:
		result["branches"][branch_id] = []

	var manifest := _load_json(ITEMS_PATH + "_manifest.json")
	if manifest.is_empty():
		push_error("ResearchLoader: Failed to load _manifest.json")
		return result

	var item_files: Array = manifest.get("items", [])
	for filename: String in item_files:
		var item := _load_json(ITEMS_PATH + filename)
		if item.is_empty():
			push_warning("ResearchLoader: Failed to load item: " + filename)
			continue

		if not _validate_item(item, filename):
			continue

		var id: String = item["id"]
		var branch: String = item["branch"]

		result["items"][id] = item

		if branch in result["branches"]:
			result["branches"][branch].append(id)
		else:
			push_warning("ResearchLoader: Unknown branch '%s' for item '%s'" % [branch, id])

	for branch_id: String in result["branches"]:
		var items: Array = result["branches"][branch_id]
		items.sort_custom(func(a: String, b: String) -> bool:
			return result["items"][a]["order"] < result["items"][b]["order"]
		)

	_cache = result
	_cache_valid = true
	return result


static func get_item(id: String) -> Dictionary:
	var tree := load_tree()
	return tree["items"].get(id, {})


static func get_all_item_ids() -> Array[String]:
	var tree := load_tree()
	var ids: Array[String] = []
	for id: String in tree["items"]:
		ids.append(id)
	return ids


static func invalidate_cache() -> void:
	_cache_valid = false
	_cache = {}


static func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("ResearchLoader: File not found: " + path)
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("ResearchLoader: Cannot open file: " + path)
		return {}

	var json_string := file.get_as_text()
	var json := JSON.new()
	var error := json.parse(json_string)
	if error != OK:
		push_error("ResearchLoader: JSON parse error in %s: %s" % [path, json.get_error_message()])
		return {}

	if json.data is not Dictionary:
		push_error("ResearchLoader: Expected Dictionary in: " + path)
		return {}

	return json.data


static func _validate_item(item: Dictionary, filename: String) -> bool:
	var required_fields := ["id", "branch", "order", "name", "cost", "requires"]
	for field: String in required_fields:
		if field not in item:
			push_error("ResearchLoader: Missing required field '%s' in %s" % [field, filename])
			return false
	return true
