extends Node2D

var level: int = 1
var current_level_root: Node = null


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	current_level_root = get_node("LevelRoot")
	
	var exit = current_level_root.get_node_or_null("Exit")
	if exit:
		exit.body_entered.connect(_on_exit_body_entered)

 # LEVEL MANAGMENT

func _load_level(level_number: int) -> void:
	if current_level_root:
		current_level_root.queue_free()
		
		
 # CHANGE LEVEL
	var level_path ="res://Scenes/levels/level_%s.tscn" % level_number
	current_level_root = load(level_path).instantiate()
	add_child(current_level_root)
	current_level_root.name = "LevelRoot"
	
func 

 # SIGNAL HANDLES

func _on_exit_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		level += 1
		print(level)
		call_deferred("_load_level",level)
	
	
