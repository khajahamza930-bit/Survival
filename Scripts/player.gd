
extends CharacterBody2D

signal died

const SPEED: float = 300.0

var last_direction: Vector2 = Vector2.RIGHT
var is_attacking: bool = false
var hitbox_offset: Vector2
var alive: bool = true
var max_health: int
var health: int
var strength: int = 20

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var take_damage_sound: AudioStreamPlayer2D = $TakeDamage
@onready var swing_sword_sound: AudioStreamPlayer2D = $SwingSword
@onready var hitbox: Area2D = $Hitbox
@onready var damage_cooldown: Timer = $DamageCooldown


func _ready() -> void:
	# Load health from PlayerStats
	max_health = PlayerStats.max_health
	health = clampi(PlayerStats.health, 0, max_health)

	PlayerStats.health = health

	hitbox_offset = hitbox.position
	hitbox.monitoring = false

	if health <= 0:
		die()


func _physics_process(_delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if Input.is_action_just_pressed("attack"):
		attack()
		return

	process_movement()
	process_animation()
	move_and_slide()


# MOVEMENT

func process_movement() -> void:
	var direction := Input.get_vector("left", "right", "up", "down")

	if direction != Vector2.ZERO:
		velocity = direction * SPEED
		last_direction = direction
		update_hitbox_offset()
	else:
		velocity = Vector2.ZERO


# ANIMATION

func process_animation() -> void:
	if is_attacking or not alive:
		return

	if velocity != Vector2.ZERO:
		play_animation("run", last_direction)
	else:
		play_animation("idle", last_direction)


func play_animation(prefix: String, dir: Vector2) -> void:
	if dir.x != 0:
		animated_sprite_2d.flip_h = dir.x < 0
		animated_sprite_2d.play(prefix + "_right")
	elif dir.y < 0:
		animated_sprite_2d.play(prefix + "_up")
	elif dir.y > 0:
		animated_sprite_2d.play(prefix + "_down")


# ATTACKING

func attack() -> void:
	if not alive or is_attacking:
		return

	is_attacking = true
	velocity = Vector2.ZERO

	update_hitbox_offset()

	hitbox.set_deferred("monitoring", true)

	swing_sword_sound.play()

	play_animation("attack", last_direction)

	print("PLAYER ATTACKING!")


# ANIMATION FINISHED

func _on_animated_sprite_2d_animation_finished() -> void:
	if animated_sprite_2d.animation == "dying":
		return

	if is_attacking:
		is_attacking = false
		hitbox.set_deferred("monitoring", false)

		print("ATTACK FINISHED!")


# HITBOX POSITION

func update_hitbox_offset() -> void:
	var x := hitbox_offset.x
	var y := hitbox_offset.y

	match last_direction:
		Vector2.LEFT:
			hitbox.position = Vector2(-x, y)

		Vector2.RIGHT:
			hitbox.position = Vector2(x, y)

		Vector2.UP:
			hitbox.position = Vector2(y, -x)

		Vector2.DOWN:
			hitbox.position = Vector2(-y, x)


# PLAYER RECEIVES DAMAGE

func take_damage(amount: int) -> void:
	if not alive:
		return

	if amount <= 0:
		return

	if damage_cooldown.time_left > 0:
		return

	if health <= 0:
		die()
		return

	if not take_damage_sound.is_playing():
		take_damage_sound.play()

	health = clampi(health - amount, 0, max_health)
	PlayerStats.health = health

	print("PLAYER TOOK DAMAGE!")
	print("PLAYER HEALTH: ", health)

	if health <= 0:
		print("PLAYER DEFEATED!")
		die()
		return

	# Temporary invincibility after damage
	damage_cooldown.start()


# PLAYER ATTACKS SLIME

func _on_hitbox_body_entered(body: Node2D) -> void:
	if not alive or not is_attacking:
		return

	print("PLAYER HITBOX DETECTED: ", body.name)

	if body.name.to_lower().begins_with("slime"):
		print("SLIME HIT!")

		if body.has_method("take_damage"):
			body.take_damage(strength, global_position)


# PLAYER DEATH

func die() -> void:
	if not alive:
		return

	alive = false
	is_attacking = false
	velocity = Vector2.ZERO

	hitbox.set_deferred("monitoring", false)
	damage_cooldown.stop()

	# Start the complete death animation
	animated_sprite_2d.play("dying")

	print("PLAYER DIED!")

	# Wait until the death animation finishes
	await animated_sprite_2d.animation_finished

	# Hold the final lying-down frame
	animated_sprite_2d.stop()
	animated_sprite_2d.frame = animated_sprite_2d.sprite_frames.get_frame_count("dying") - 1

	print("PLAYER IS LYING DOWN!")

	# Notify the main level script
	died.emit()
