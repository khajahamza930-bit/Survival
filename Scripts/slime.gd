
extends CharacterBody2D

const SPEED: int = 100
const KNOCKBACK_FORCE: int = 100

var is_alive: bool = true
var health: int = 100
var target: Node2D = null

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var sight: Area2D = $Sight
@onready var take_damage_sound: AudioStreamPlayer2D = $TakeDamage
@onready var health_bar: Node2D = $HealthBar


func _ready() -> void:
	print("Slime is ready!")

	if not sight.body_entered.is_connected(_on_sight_body_entered):
		sight.body_entered.connect(_on_sight_body_entered)

	if not sight.body_exited.is_connected(_on_sight_body_exited):
		sight.body_exited.connect(_on_sight_body_exited)

	animated_sprite_2d.play("idle")


func _physics_process(_delta: float) -> void:
	if not is_alive:
		return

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
	if not is_alive:
		return

	health -= damage
	health_bar.update_health(health)
	health = max(health, 0)

	print("SLIME TOOK DAMAGE!")
	print("Remaining Health: ", health)

	take_damage_sound.pitch_scale = 0.5
	take_damage_sound.play()

	if health <= 0:
		_die()
		return

	# KNOCKBACK
	var knockback_direction = (position - attacker_position).normalized()
	var target_position = position + knockback_direction * KNOCKBACK_FORCE

	var tween = create_tween()
	tween.tween_property(self, "position", target_position, 0.5)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)


# DEATH

func _die() -> void:
	is_alive = false
	target = null
	velocity = Vector2.ZERO

	print("SLIME DEFEATED!")

	# Disable collision when dying
	$CollisionShape2D.set_deferred("disabled", true)
	$Sight/CollisionShape2D.set_deferred("disabled", true)

	# Play death animation
	animated_sprite_2d.play("die")

	if not animated_sprite_2d.animation_finished.is_connected(_on_death_animation_finished):
		animated_sprite_2d.animation_finished.connect(
			_on_death_animation_finished,
			CONNECT_ONE_SHOT
		)


func _on_death_animation_finished() -> void:
	if animated_sprite_2d.animation == "die":
		print("Death animation finished!")
		queue_free()


# PLAYER ENTERS SIGHT

func _on_sight_body_entered(body: Node2D) -> void:
	if not is_alive:
		return

	print("BODY ENTERED: ", body.name)

	if body.name.to_lower() == "player":
		print("PLAYER DETECTED!")
		target = body


# PLAYER LEAVES SIGHT

func _on_sight_body_exited(body: Node2D) -> void:
	if not is_alive:
		return

	print("BODY EXITED: ", body.name)

	if body == target:
		print("PLAYER LEFT SIGHT!")

		target = null
		velocity = Vector2.ZERO
		animated_sprite_2d.play("idle")
