class_name ResearchManualPanel
extends RefCounted

var _rich_text: RichTextLabel
var _meta_progression: MetaProgression


func setup(rich_text: RichTextLabel, progression: MetaProgression) -> void:
	_rich_text = rich_text
	_meta_progression = progression


func display_item(item_id: String) -> void:
	if not _rich_text or not _meta_progression:
		return

	var info := _meta_progression.get_unlock_info(item_id)
	if info.is_empty():
		display_placeholder()
		return

	var lines: Array[String] = []
	var bright := _get_color_hex(TerminalColors.PHOSPHOR_BRIGHT)
	var normal := _get_color_hex(TerminalColors.PHOSPHOR_NORMAL)
	var dim := _get_color_hex(TerminalColors.PHOSPHOR_DIM)
	var faint := _get_color_hex(TerminalColors.PHOSPHOR_FAINT)
	var warning := _get_color_hex(TerminalColors.ACCENT_WARNING)

	var item_id_upper := item_id.to_upper()
	lines.append("[color=%s]%s(1)%sResearch Manual[/color]" % [bright, item_id_upper, "        "])
	lines.append("")

	lines.append("[color=%s]NAME[/color]" % bright)
	var synopsis_short: String = info.get("synopsis", "No description available.")
	lines.append("[color=%s]       %s - %s[/color]" % [normal, item_id, _truncate(synopsis_short, 40)])
	lines.append("")

	lines.append("[color=%s]SYNOPSIS[/color]" % bright)
	lines.append("[color=%s]       %s[/color]" % [normal, synopsis_short])
	lines.append("")

	lines.append("[color=%s]DESCRIPTION[/color]" % bright)
	var description: String = info.get("description", "No detailed description.")
	var desc_lines := _wrap_text(description, 50)
	for line: String in desc_lines:
		lines.append("[color=%s]       %s[/color]" % [dim, line])
	lines.append("")

	lines.append("[color=%s]COST[/color]" % bright)
	var cost: int = info.get("cost", 0)
	lines.append("[color=%s]       %d Data[/color]" % [warning, cost])
	lines.append("")

	lines.append("[color=%s]REQUIRES[/color]" % bright)
	var requires: Array = info.get("requires", [])
	if requires.is_empty():
		lines.append("[color=%s]       None (Branch Root)[/color]" % dim)
	else:
		var req_names: Array[String] = []
		for req_id: String in requires:
			var req_info := _meta_progression.get_unlock_info(req_id)
			req_names.append(req_info.get("name", req_id))
		lines.append("[color=%s]       %s[/color]" % [normal, ", ".join(req_names)])
	lines.append("")

	lines.append("[color=%s]STATUS[/color]" % bright)
	var status_line := _get_status_line(info)
	lines.append("       %s" % status_line)
	lines.append("")

	var see_also: Array = info.get("see_also", [])
	if not see_also.is_empty():
		lines.append("[color=%s]SEE ALSO[/color]" % bright)
		var refs: Array[String] = []
		for ref_id: String in see_also:
			refs.append("%s(1)" % ref_id)
		lines.append("[color=%s]       %s[/color]" % [faint, ", ".join(refs)])

	_rich_text.text = "\n".join(lines)


func display_placeholder() -> void:
	if not _rich_text:
		return
	var dim := _get_color_hex(TerminalColors.PHOSPHOR_DIM)
	_rich_text.text = "[color=%s]Select a research item to view details.\n\nUse arrow keys to navigate.\nPress ENTER to purchase or toggle branches.[/color]" % dim


func _get_status_line(info: Dictionary) -> String:
	var bright := _get_color_hex(TerminalColors.PHOSPHOR_BRIGHT)
	var warning := _get_color_hex(TerminalColors.ACCENT_WARNING)
	var danger := _get_color_hex(TerminalColors.ACCENT_DANGER)
	var dim := _get_color_hex(TerminalColors.PHOSPHOR_DIM)

	if info.get("owned", false):
		return "[color=%s][OWNED][/color]" % bright

	if not info.get("prerequisites_met", true):
		var requires: Array = info.get("requires", [])
		var missing: Array[String] = []
		for req_id: String in requires:
			if not _meta_progression.is_unlocked(req_id):
				var req_info := _meta_progression.get_unlock_info(req_id)
				missing.append(req_info.get("name", req_id))
		return "[color=%s][LOCKED - Requires: %s][/color]" % [danger, ", ".join(missing)]

	if info.get("affordable", false):
		var cost: int = info.get("cost", 0)
		return "[color=%s][AVAILABLE - Press ENTER to purchase][/color]" % warning

	var cost: int = info.get("cost", 0)
	var currency: int = _meta_progression.currency
	var needed: int = cost - currency
	return "[color=%s][INSUFFICIENT DATA - Need %d more][/color]" % [dim, needed]


func _wrap_text(text: String, max_width: int) -> Array[String]:
	var lines: Array[String] = []
	var paragraphs := text.split("\n")

	for para: String in paragraphs:
		if para.is_empty():
			lines.append("")
			continue

		var words := para.split(" ")
		var current_line := ""

		for word: String in words:
			if current_line.is_empty():
				current_line = word
			elif current_line.length() + 1 + word.length() <= max_width:
				current_line += " " + word
			else:
				lines.append(current_line)
				current_line = word

		if not current_line.is_empty():
			lines.append(current_line)

	return lines


func _truncate(text: String, max_len: int) -> String:
	if text.length() <= max_len:
		return text
	return text.substr(0, max_len - 3) + "..."


func _get_color_hex(color: Color) -> String:
	return "#" + color.to_html(false)
