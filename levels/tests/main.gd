extends Node2D

const SCENE_GALAXY_NODE := preload("res://components/units/galaxy_node.tscn")
const SCENE_PROBE := preload("res://components/units/probe.tscn")

# Hardcoded 10-node galaxy for walking skeleton
var dictGalaxyNodes := {
	0: {"position": Vector2(150, 300), "connections": [1, 2]},
	1: {"position": Vector2(300, 150), "connections": [0, 3, 4]},
	2: {"position": Vector2(300, 450), "connections": [0, 5]},
	3: {"position": Vector2(500, 100), "connections": [1, 6]},
	4: {"position": Vector2(500, 250), "connections": [1, 5, 6, 7]},
	5: {"position": Vector2(500, 400), "connections": [2, 4, 8]},
	6: {"position": Vector2(700, 175), "connections": [3, 4, 7, 9]},
	7: {"position": Vector2(700, 325), "connections": [4, 6, 8, 9]},
	8: {"position": Vector2(700, 475), "connections": [5, 7]},
	9: {"position": Vector2(900, 250), "connections": [6, 7]},
}

var dictNodeOwnership := {}
var dictNodeInstances := {}
var intPlayerMetal := 0

@onready var nodeConnections := $GalaxyMap/Connections
@onready var nodeNodes := $GalaxyMap/Nodes
@onready var nodeProbe: Area2D = null
@onready var labelMetal := $UI/MetalLabel
@onready var timerResource := $ResourceTimer


func _ready() -> void:
	_initialize_ownership()
	_spawn_galaxy_nodes()
	_draw_connections()
	_spawn_probe()
	_update_ui()
	timerResource.timeout.connect(_on_resource_tick)


func _initialize_ownership() -> void:
	for node_id in dictGalaxyNodes:
		dictNodeOwnership[node_id] = "neutral"
	dictNodeOwnership[0] = "player"


func _spawn_galaxy_nodes() -> void:
	for node_id in dictGalaxyNodes:
		var node_data: Dictionary = dictGalaxyNodes[node_id]
		var instance: Area2D = SCENE_GALAXY_NODE.instantiate()
		instance.intNodeId = node_id
		instance.position = node_data["position"]
		instance.clicked.connect(_on_node_clicked)
		nodeNodes.add_child(instance)
		dictNodeInstances[node_id] = instance
		instance.set_ownership(dictNodeOwnership[node_id])


func _draw_connections() -> void:
	var drawn_pairs := {}

	for node_id in dictGalaxyNodes:
		var node_data: Dictionary = dictGalaxyNodes[node_id]
		var from_pos: Vector2 = node_data["position"]

		for connected_id in node_data["connections"]:
			var pair_key := _make_pair_key(node_id, connected_id)
			if pair_key in drawn_pairs:
				continue

			drawn_pairs[pair_key] = true
			var to_pos: Vector2 = dictGalaxyNodes[connected_id]["position"]
			_create_connection_line(from_pos, to_pos)


func _make_pair_key(a: int, b: int) -> String:
	if a < b:
		return "%d-%d" % [a, b]
	return "%d-%d" % [b, a]


func _create_connection_line(from_pos: Vector2, to_pos: Vector2) -> void:
	var line := Line2D.new()
	line.points = [from_pos, to_pos]
	line.width = 2.0
	line.default_color = Color(0.4, 0.4, 0.4, 0.6)
	nodeConnections.add_child(line)


func _spawn_probe() -> void:
	nodeProbe = SCENE_PROBE.instantiate()
	nodeProbe.position = dictGalaxyNodes[0]["position"]
	nodeProbe.intCurrentNodeId = 0
	nodeProbe.arrived.connect(_on_probe_arrived)
	add_child(nodeProbe)


func _on_node_clicked(node_id: int) -> void:
	if nodeProbe.state != nodeProbe.State.IDLE:
		return

	var current_node_id: int = nodeProbe.intCurrentNodeId
	var connections: Array = dictGalaxyNodes[current_node_id]["connections"]

	if node_id in connections:
		var target_pos: Vector2 = dictGalaxyNodes[node_id]["position"]
		nodeProbe.move_to_node(target_pos, node_id)


func _on_probe_arrived(node_id: int) -> void:
	if dictNodeOwnership[node_id] == "neutral":
		dictNodeOwnership[node_id] = "player"
		dictNodeInstances[node_id].set_ownership("player")


func _on_resource_tick() -> void:
	var metal_rate := 0
	for node_id in dictNodeOwnership:
		if dictNodeOwnership[node_id] == "player":
			metal_rate += 1
	intPlayerMetal += metal_rate
	_update_ui()


func _update_ui() -> void:
	labelMetal.text = "Metal: %d" % intPlayerMetal
