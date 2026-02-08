class_name GalaxyData
extends Resource

@export var nodes: Dictionary = {}  # id -> {position: Vector2, connections: Array[int]}
var wormhole_pairs: Array[Array] = []  # [[node_a, node_b], ...]
var hazard_nodes: Array[int] = []  # nodes with gas nebula hazard
