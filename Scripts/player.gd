
extends CharacterBody2D

const SPEED: float = 300.0

var last_direction: Vector2 = Vector2.RIGHT
var is_attacking: bool = false
var hitbox_offset: Vector2
var max_health: int
var health: int
var strength: int = 20

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var take_damage_sound: AudioStreamPlayer2D = $TakeDamage
@onready var swing_sword_sound: AudioStreamPlayer2D = $SwingSword
@onready var hitbox: Area2D = $Hitbox
@onready var damage_cooldown: Timer = $DamageCooldown


func _ready() -> void:
	# Load health from signleton
	health = PlayerStats.health
	max_health = PlayerStats.max_health
	hitbox_offset = hitbox.position
	hitbox.monitoring = false


func _physics_process(_delta: float) -> void:

	if Input.is_action_just_pressed("attack") and not is_attacking:
		attack()

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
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
	if is_attacking:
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
	is_attacking = true

	hitbox.monitoring = true

	swing_sword_sound.play()

	play_animation("attack", last_direction)

	print("PLAYER ATTACKING!")


func _on_animated_sprite_2d_animation_finished() -> void:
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
	if damage_cooldown.time_left > 0:
		return
	if health <= 0:
		return
	if not take_damage_sound.is_playing():
		take_damage_sound.play()

	health = max(health - amount, 0)
	PlayerStats.health = health

	print("PLAYER TOOK DAMAGE!")
	print("PLAYER HEALTH: ", health)

	if health <= 0:
		print("PLAYER DEFEATED!")

	# Make player invincible for a short time
	damage_cooldown.start()


# PLAYER ATTACKS SLIME

func _on_hitbox_body_entered(body: Node2D) -> void:
	print("PLAYER HITBOX DETECTED: ", body.name)

	if not is_attacking:
		return

	if body.name.to_lower().begins_with("slime"):
		print("SLIME HIT!")

		if body.has_method("take_damage"):
			body.take_damage(strength, global_position)
