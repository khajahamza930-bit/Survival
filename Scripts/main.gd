extends Node2D

@onready var hud: CanvasLayer = $HUD

var level: int = 0
var current_level_root: Node = null
var is_transitioning: bool = false
var is_restarting: bool = false


func _ready() -> void:
	current_level_root = get_node_or_null("LevelRoot")

	if current_level_root == null:
		push_error("LevelRoot not found! Check main.tscn scene tree.")
		return

	print("Base Level loaded!")
	_setup_level(current_level_root)


# FIND NODE RECURSIVELY

func _find_node_by_name(parent: Node, target_name: String) -> Node:
	if parent.name.to_lower() == target_name.to_lower():
		return parent

	for child in parent.get_children():
		var found := _find_node_by_name(child, target_name)

		if found != null:
			return found

	return null


# LEVEL MANAGEMENT

func _load_level(level_number: int) -> void:
	var level_path := "res://Scenes/levels/level_%s.tscn" % level_number

	if not ResourceLoader.exists(level_path):
		push_error("Level scene not found: " + level_path)
		is_transitioning = false
		is_restarting = false
		return

	var packed_scene := load(level_path) as PackedScene

	if packed_scene == null:
		push_error("Failed to load level: " + level_path)
		is_transitioning = false
		is_restarting = false
		return

	var new_level := packed_scene.instantiate()

	if new_level == null:
		push_error("Failed to instantiate level: " + level_path)
		is_transitioning = false
		is_restarting = false
		return

	if current_level_root != null:
		remove_child(current_level_root)
		current_level_root.queue_free()

	current_level_root = new_level
	current_level_root.name = "LevelRoot"
	add_child(current_level_root)

	print("Level ", level_number, " loaded successfully!")

	_setup_level(current_level_root)


# FADE TRANSITION

func _transition_to_level(level_number: int) -> void:
	print("Fading out...")

	await hud.fade(1.0)

	print("Loading level ", level_number, "...")

	_load_level(level_number)

	# Allow the new level and its nodes to enter the scene tree.
	await get_tree().process_frame

	print("Fading back in...")

	await hud.fade(0.0)

	print("Transition completed!")


# SETUP LEVEL

func _setup_level(level_root: Node) -> void:
	var player := _find_node_by_name(level_root, "player")

	if player == null:
		push_error("Player node not found in level!")
		is_transitioning = false
		is_restarting = false
		return

	print("Player found: ", player.get_path())

	if not player.has_signal("died"):
		push_error("Player does not have a died signal!")
		is_transitioning = false
		is_restarting = false
		return

	if not player.is_connected("died", _on_player_died):
		player.connect("died", _on_player_died)

	var exit := _find_node_by_name(level_root, "Exit")

	if exit == null:
		push_warning("Exit node not found in level!")
		is_transitioning = false
		is_restarting = false
		return

	if not exit is Area2D:
		push_error("Exit must be an Area2D node!")
		is_transitioning = false
		is_restarting = false
		return

	if not exit.body_entered.is_connected(_on_exit_body_entered):
		exit.body_entered.connect(_on_exit_body_entered)

	print("Level setup completed!")

	is_transitioning = false
	is_restarting = false


# EXIT SIGNAL HANDLER

func _on_exit_body_entered(body: Node2D) -> void:
	if body.name.to_lower() != "player":
		return

	if is_transitioning or is_restarting:
		return

	if level >= 3:
		print("Congratulations! All levels completed!")
		return

	is_transitioning = true

	level += 1

	print("Moving to Level ", level)

	_transition_to_level(level)


# PLAYER DEATH HANDLER

func _on_player_died() -> void:
	if is_restarting:
		return

	is_restarting = true
	is_transitioning = true

	print("PLAYER DIED!")
	print("Waiting before restarting Level 1...")

	_restart_level_after_death()


# RESTART AFTER DEATH

func _restart_level_after_death() -> void:
	await get_tree().create_timer(2.0).timeout

	print("Restarting Level 1...")

	level = 1

	# Restore player health before creating the new player.
	PlayerStats.reset()

	await _transition_to_level(level)
