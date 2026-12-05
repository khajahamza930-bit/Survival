extends CharacterBody2D

const SPEED: float = 100.0

var target: Node2D = null

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var sight: Area2D = $Sight


func _ready() -> void:
	# Ensure idle plays immediately when the Slime spawns.
	_play_animation("idle")

	# Safeguard: ensure Sight signals are connected even if disconnected in the editor.
	if not sight.body_entered.is_connected(_on_sight_body_entered):
		sight.body_entered.connect(_on_sight_body_entered)
	if not sight.body_exited.is_connected(_on_sight_body_exited):
		sight.body_exited.connect(_on_sight_body_exited)


func _physics_process(_delta: float) -> void:
	if target != null:
		_attack()
	else:
		velocity = Vector2.ZERO
		move_and_slide()


func _attack() -> void:
	if not is_instance_valid(target):
		target = null
		velocity = Vector2.ZERO
		_play_animation("idle")
		return

	var to_target: Vector2 = target.global_position - global_position
	if to_target.length() > 1.0:
		velocity = to_target.normalized() * SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	_play_animation("attack")


func _play_animation(anim_name: StringName) -> void:
	if animated_sprite_2d.sprite_frames == null:
		push_warning("Slime AnimatedSprite2D has no SpriteFrames assigned.")
		return
	if not animated_sprite_2d.sprite_frames.has_animation(anim_name):
		push_warning("Slime is missing animation: " + String(anim_name))
		return
	if animated_sprite_2d.animation != anim_name or not animated_sprite_2d.is_playing():
		animated_sprite_2d.play(anim_name)


func _on_sight_body_entered(body: Node2D) -> void:
	print("BODY ENTERED: ", body.name, " | groups: ", body.get_groups())

	if body.is_in_group("player") or body.name == "Player":
		print("PLAYER DETECTED!")
		target = body


func _on_sight_body_exited(body: Node2D) -> void:
	print("BODY EXITED: ", body.name)

	if body == target:
		target = null
		velocity = Vector2.ZERO
		_play_animation("idle")
		print("PLAYER LEFT SIGHT!")
