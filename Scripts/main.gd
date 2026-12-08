
extends Node2D

var level: int = 0
var current_level_root: Node = null
var is_transitioning: bool = false

# Called when the node enters the scene tree.
func _ready() -> void:
	current_level_root = get_node_or_null("LevelRoot")

	if current_level_root == null:
		push_error("LevelRoot not found! Check main.tscn scene tree.")
		return

	print("Base Level loaded!")
	_setup_level(current_level_root)


# LEVEL MANAGEMENT

func _load_level(level_number: int) -> void:

	var level_path := "res://Scenes/levels/level_%s.tscn" % level_number

	# Check whether the level exists.
	if not ResourceLoader.exists(level_path):
		push_error("Level scene not found: " + level_path)
		is_transitioning = false
		return

	# Load the new level before removing the current one.
	var packed_scene: PackedScene = load(level_path)

	if packed_scene == null:
		push_error("Failed to load level: " + level_path)
		is_transitioning = false
		return

	var new_level = packed_scene.instantiate()

	if new_level == null:
		push_error("Failed to instantiate level: " + level_path)
		is_transitioning = false
		return

	# Remove the previous level.
	if current_level_root:
		remove_child(current_level_root)
		current_level_root.queue_free()

	# Add the new level.
	current_level_root = new_level
	current_level_root.name = "LevelRoot"
	add_child(current_level_root)

	print("Level ", level_number, " loaded successfully!")

	_setup_level(current_level_root)


# SETUP LEVEL

func _setup_level(level_root: Node) -> void:

	var exit = level_root.get_node_or_null("Exit")

	if exit == null:
		push_warning("Exit node not found in level!")
		is_transitioning = false
		return

	if not exit is Area2D:
		push_error("Exit must be an Area2D node!")
		is_transitioning = false
		return

	if not exit.body_entered.is_connected(_on_exit_body_entered):
		exit.body_entered.connect(_on_exit_body_entered)

	is_transitioning = false


# EXIT SIGNAL HANDLER

func _on_exit_body_entered(body: Node2D) -> void:

	# Check if the entering body is the player.
	if body.name.to_lower() != "player":
		return

	# Prevent multiple transitions.
	if is_transitioning:
		return

	is_transitioning = true

	print("Player reached the exit!")

	# Finish after Level 2.
	if level >= 2:
		print("Congratulations! All levels completed!")
		is_transitioning = false
		return

	# Move to the next level.
	level += 1

	print("Moving to Level ", level)

	call_deferred("_load_level", level)
