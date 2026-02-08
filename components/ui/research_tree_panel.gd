class_name ResearchTreePanel
extends RefCounted

signal item_selected(id: String)
signal item_activated(id: String)
signal branch_toggled(branch_id: String)

var _rich_text: RichTextLabel
var _meta_progression: MetaProgression
var _research_tree: Dictionary = {}

var _collapsed_branches: Dictionary = {}
var _selected_index: int = 0
var _navigable_items: Array = []  # Array of {type: "branch"|"item", id: String}


func setup(rich_text: RichTextLabel, progression: MetaProgression) -> void:
	_rich_text = rich_text
	_meta_progression = progression
	_research_tree = progression.get_research_tree()
	_build_navigable_list()
	render()


func _build_navigable_list() -> void:
	_navigable_items.clear()
	var branch_order: Array = _research_tree.get("branch_order", [])

	for branch_id: String in branch_order:
		_navigable_items.append({"type": "branch", "id": branch_id})

		if _collapsed_branches.get(branch_id, false):
			continue

		var item_ids: Array = _research_tree["branches"].get(branch_id, [])
		for item_id: String in item_ids:
			_navigable_items.append({"type": "item", "id": item_id})


func render() -> void:
	if not _rich_text:
		return

	var lines: Array[String] = []
	var branch_order: Array = _research_tree.get("branch_order", [])
	var branch_names: Dictionary = _research_tree.get("branch_names", {})
	var nav_index := 0

	for i: int in branch_order.size():
		var branch_id: String = branch_order[i]
		var branch_name: String = branch_names.get(branch_id, branch_id.to_upper())
		var is_last_branch: bool = (i == branch_order.size() - 1)
		var is_collapsed: bool = _collapsed_branches.get(branch_id, false)
		var is_selected: bool = (nav_index == _selected_index)

		var branch_prefix := "└─ " if is_last_branch else "├─ "
		var collapse_indicator := "[+]" if is_collapsed else "[-]"

		var branch_color := _get_color_hex(TerminalColors.PHOSPHOR_BRIGHT)
		var indicator_color := branch_color if is_selected else "#00000000"
		lines.append("[color=%s]>>[/color][color=%s] %s%s %s[/color]" % [indicator_color, branch_color, branch_prefix, collapse_indicator, branch_name])
		nav_index += 1

		if is_collapsed:
			continue

		var item_ids: Array = _research_tree["branches"].get(branch_id, [])
		var vert_line := "   " if is_last_branch else "│  "

		for j: int in item_ids.size():
			var item_id: String = item_ids[j]
			var item: Dictionary = _research_tree["items"].get(item_id, {})
			var is_last_item: bool = (j == item_ids.size() - 1)
			var item_selected: bool = (nav_index == _selected_index)

			var line := _render_item_line(item, is_last_item, vert_line, item_selected)
			lines.append(line)
			nav_index += 1

	_rich_text.text = "\n".join(lines)


func _render_item_line(item: Dictionary, is_last: bool, vert_line: String, is_selected: bool) -> String:
	var item_prefix := "└─ " if is_last else "├─ "

	var is_owned: bool = _meta_progression.is_unlocked(item["id"])
	var can_purchase: bool = _meta_progression.can_purchase(item["id"])

	var status_char := "[?]"
	var item_color := _get_color_hex(TerminalColors.PHOSPHOR_FAINT)

	if is_owned:
		status_char = "[x]"
		item_color = _get_color_hex(TerminalColors.PHOSPHOR_NORMAL)
	elif can_purchase:
		status_char = "[ ]"
		item_color = _get_color_hex(TerminalColors.ACCENT_WARNING)
	else:
		status_char = "[ ]"
		item_color = _get_color_hex(TerminalColors.PHOSPHOR_FAINT)

	var name: String = item.get("name", "Unknown")
	var cost: int = item.get("cost", 0)

	var cost_display := ""
	if not is_owned:
		cost_display = " .... %d" % cost

	var indicator_color := item_color if is_selected else "#00000000"
	return "[color=%s]>>[/color][color=%s] %s%s%s %s%s[/color]" % [indicator_color, item_color, vert_line, item_prefix, status_char, name, cost_display]


func navigate_up() -> void:
	if _navigable_items.is_empty():
		return
	_selected_index = (_selected_index - 1) if _selected_index > 0 else _navigable_items.size() - 1
	render()
	_emit_selection()


func navigate_down() -> void:
	if _navigable_items.is_empty():
		return
	_selected_index = (_selected_index + 1) % _navigable_items.size()
	render()
	_emit_selection()


func activate_selected() -> void:
	if _navigable_items.is_empty():
		return

	var selected: Dictionary = _navigable_items[_selected_index]
	if selected["type"] == "branch":
		_toggle_branch(selected["id"])
	else:
		item_activated.emit(selected["id"])


func _toggle_branch(branch_id: String) -> void:
	_collapsed_branches[branch_id] = not _collapsed_branches.get(branch_id, false)
	_build_navigable_list()
	_selected_index = mini(_selected_index, _navigable_items.size() - 1)
	render()
	branch_toggled.emit(branch_id)


func _emit_selection() -> void:
	if _navigable_items.is_empty():
		return

	var selected: Dictionary = _navigable_items[_selected_index]
	if selected["type"] == "item":
		item_selected.emit(selected["id"])
	else:
		item_selected.emit("")


func get_selected_item_id() -> String:
	if _navigable_items.is_empty():
		return ""

	var selected: Dictionary = _navigable_items[_selected_index]
	if selected["type"] == "item":
		return selected["id"]
	return ""


func refresh() -> void:
	render()


func _get_color_hex(color: Color) -> String:
	return "#" + color.to_html(false)
