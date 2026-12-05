
extends CharacterBody2D

const SPEED: int = 100
const KNOCKBACK_FORCE: int = 100

var health: int = 100
var target: Node2D = null

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var sight: Area2D = $Sight
@onready var take_damage_sound: AudioStreamPlayer2D = $TakeDamage


func _ready() -> void:
	print("Slime is ready!")

	if not sight.body_entered.is_connected(_on_sight_body_entered):
		sight.body_entered.connect(_on_sight_body_entered)

	if not sight.body_exited.is_connected(_on_sight_body_exited):
		sight.body_exited.connect(_on_sight_body_exited)

	animated_sprite_2d.play("idle")


func _physics_process(_delta: float) -> void:
	if target != null:
		if not is_instance_valid(target):
			target = null
			velocity = Vector2.ZERO
			animated_sprite_2d.play("idle")
			return

		_attack()
	else:
		velocity = Vector2.ZERO
		move_and_slide()


# FOLLOW PLAYER

func _attack() -> void:
	var direction = (target.global_position - global_position).normalized()

	velocity = direction * SPEED

	move_and_slide()

	animated_sprite_2d.play("attack")


# TAKE DAMAGE

func take_damage(damage: int, attacker_position: Vector2) -> void:
	if health <= 0:
		return

	health -= damage
	health = max(health, 0)

	print("SLIME TOOK DAMAGE!")
	print("Remaining Health: ", health)
	take_damage_sound.play()
	
	# knockback
	var knockback_direction = (position - attacker_position).normalized()
	var target_position = position + knockback_direction * KNOCKBACK_FORCE
	
	var tween = create_tween()
	tween.tween_property(self, "position", target_position, 0.5)

	if health <= 0:
		print("SLIME DEFEATED!")
		queue_free()


# PLAYER ENTERS SIGHT

func _on_sight_body_entered(body: Node2D) -> void:
	print("BODY ENTERED: ", body.name)

	if body.name.to_lower() == "player":
		print("PLAYER DETECTED!")
		target = body


# PLAYER LEAVES SIGHT

func _on_sight_body_exited(body: Node2D) -> void:
	print("BODY EXITED: ", body.name)

	if body == target:
		print("PLAYER LEFT SIGHT!")

		target = null
		velocity = Vector2.ZERO
		animated_sprite_2d.play("idle")
