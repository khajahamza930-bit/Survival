
extends CharacterBody2D

const SPEED: float = 100.0
const KNOCKBACK_FORCE: float = 100.0
const ATTACK_COOLDOWN: float = 1.0

var is_alive: bool = true
var health: int = 100
var strength: int = 10
var target: Node2D = null
var player_in_hitbox: bool = false

@onready var attack_timer: Timer = $"Attack Timer"
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var sight: Area2D = $Sight
@onready var hitbox: Area2D = $Hitbox
@onready var take_damage_sound: AudioStreamPlayer2D = $TakeDamage
@onready var health_bar: Node2D = $HealthBar


func _ready() -> void:
	print("Slime is ready!")

	if not sight.body_entered.is_connected(_on_sight_body_entered):
		sight.body_entered.connect(_on_sight_body_entered)

	if not sight.body_exited.is_connected(_on_sight_body_exited):
		sight.body_exited.connect(_on_sight_body_exited)

	if not hitbox.body_entered.is_connected(_on_hitbox_body_entered):
		hitbox.body_entered.connect(_on_hitbox_body_entered)

	if not hitbox.body_exited.is_connected(_on_hitbox_body_exited):
		hitbox.body_exited.connect(_on_hitbox_body_exited)

	if not attack_timer.timeout.is_connected(_on_attack_timer_timeout):
		attack_timer.timeout.connect(_on_attack_timer_timeout)

	attack_timer.wait_time = ATTACK_COOLDOWN
	attack_timer.one_shot = true
	attack_timer.stop()

	animated_sprite_2d.play("idle")


func _physics_process(_delta: float) -> void:
	if not is_alive:
		return

	if target != null and not is_instance_valid(target):
		target = null
		player_in_hitbox = false
		attack_timer.stop()

	if target != null:
		var distance := global_position.distance_to(target.global_position)

		if distance > 5.0:
			_attack()
		else:
			velocity = Vector2.ZERO
			move_and_slide()
			animated_sprite_2d.play("attack")
	else:
		velocity = Vector2.ZERO
		move_and_slide()
		animated_sprite_2d.play("idle")


# FOLLOW PLAYER

func _attack() -> void:
	if target == null:
		return

	var direction := (target.global_position - global_position).normalized()

	velocity = direction * SPEED
	move_and_slide()

	animated_sprite_2d.play("attack")


# HITBOX ENTERED

func _on_hitbox_body_entered(body: Node2D) -> void:
	if not is_alive:
		return

	if body == target and body.has_method("take_damage"):
		player_in_hitbox = true
		print("PLAYER ENTERED SLIME HITBOX!")

		_deal_damage()


# HITBOX EXITED

func _on_hitbox_body_exited(body: Node2D) -> void:
	if body == target:
		player_in_hitbox = false
		attack_timer.stop()

		print("PLAYER LEFT SLIME HITBOX!")


# DEAL DAMAGE

func _deal_damage() -> void:
	if not is_alive or not player_in_hitbox:
		return

	if not is_instance_valid(target):
		return

	if not target.has_method("take_damage"):
		return

	print("SLIME ATTACKED PLAYER!")

	target.take_damage(strength)

	attack_timer.start()


# ATTACK TIMER

func _on_attack_timer_timeout() -> void:
	if is_alive and player_in_hitbox:
		_deal_damage()


# TAKE DAMAGE

func take_damage(damage: int, attacker_position: Vector2) -> void:
	if not is_alive:
		return

	health = max(health - damage, 0)

	health_bar.update_health(health)

	print("SLIME TOOK DAMAGE!")
	print("SLIME HEALTH: ", health)

	take_damage_sound.pitch_scale = 0.5
	take_damage_sound.play()

	if health <= 0:
		_die()
		return

	# KNOCKBACK
	var knockback_direction := (global_position - attacker_position).normalized()
	var target_position := global_position + knockback_direction * KNOCKBACK_FORCE

	var tween := create_tween()
	tween.tween_property(self, "global_position", target_position, 0.5)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)


# DEATH

func _die() -> void:
	is_alive = false
	target = null
	player_in_hitbox = false
	velocity = Vector2.ZERO

	attack_timer.stop()

	print("SLIME DEFEATED!")

	$CollisionShape2D.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)
	sight.set_deferred("monitoring", false)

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

	if body.name.to_lower() == "player":
		print("PLAYER DETECTED!")
		target = body


# PLAYER LEAVES SIGHT

func _on_sight_body_exited(body: Node2D) -> void:
	if body == target:
		print("PLAYER LEFT SIGHT!")

		target = null
		player_in_hitbox = false
		attack_timer.stop()
		velocity = Vector2.ZERO

		if is_alive:
			animated_sprite_2d.play("idle")
