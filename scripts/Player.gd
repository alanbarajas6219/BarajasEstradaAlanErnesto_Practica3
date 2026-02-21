extends Area2D

signal hit

@export var speed = 400 # How fast the player will move (pixels/sec).

# NUEVO: invulnerabilidad tras romper escudo
@export var post_shield_invuln_time := 2.0

var screen_size # Size of the game window.

# NUEVO: estado de escudo e invulnerabilidad
var shield_ready := false
var invulnerable := false

func _ready():
	screen_size = get_viewport_rect().size
	hide()

func _process(delta):
	var velocity = Vector2.ZERO # The player's movement vector.
	if Input.is_action_pressed(&"move_right"):
		velocity.x += 1
	if Input.is_action_pressed(&"move_left"):
		velocity.x -= 1
	if Input.is_action_pressed(&"move_down"):
		velocity.y += 1
	if Input.is_action_pressed(&"move_up"):
		velocity.y -= 1

	if velocity.length() > 0:
		velocity = velocity.normalized() * speed
		$AnimatedSprite2D.play()
	else:
		$AnimatedSprite2D.stop()

	position += velocity * delta
	position = position.clamp(Vector2.ZERO, screen_size)

	if velocity.x != 0:
		$AnimatedSprite2D.animation = &"right"
		$AnimatedSprite2D.flip_v = false
		$Trail.rotation = 0
		$AnimatedSprite2D.flip_h = velocity.x < 0
	elif velocity.y != 0:
		$AnimatedSprite2D.animation = &"up"
		rotation = PI if velocity.y > 0 else 0

# --- NUEVO: se llama desde Main.gd cuando score llega a 15,30,45... ---
func grant_shield():
	shield_ready = true
	# Feedback visual: tono cian (indica escudo listo)
	$AnimatedSprite2D.modulate = Color(0.6, 1.0, 1.0)

func start(pos):
	position = pos
	rotation = 0
	show()
	$CollisionShape2D.disabled = false

	# NUEVO: reset estados al iniciar
	shield_ready = false
	invulnerable = false
	$AnimatedSprite2D.modulate = Color(1, 1, 1)

# NUEVO: activa invulnerabilidad real (deshabilita colisión) por X segundos
func _set_invulnerable(seconds: float) -> void:
	invulnerable = true
	$CollisionShape2D.set_deferred(&"disabled", true)

	# Feedback visual (opcional): “gris” durante invulnerabilidad
	$AnimatedSprite2D.modulate = Color(1.0, 1.0, 1.0, 0.6)

	await get_tree().create_timer(seconds).timeout

	invulnerable = false
	$CollisionShape2D.set_deferred(&"disabled", false)

	# Si tienes escudo listo, vuelve a cian; si no, normal
	if shield_ready:
		$AnimatedSprite2D.modulate = Color(0.6, 1.0, 1.0)
	else:
		$AnimatedSprite2D.modulate = Color(1, 1, 1, 1)

func _on_Player_body_entered(_body):
	# Si ya estás invulnerable, ignorar el golpe
	if invulnerable:
		return

	# Si hay escudo, se rompe y activas invulnerabilidad 4s
	if shield_ready:
		shield_ready = false
		# Rompe escudo → invulnerable 2 segundos
		_set_invulnerable(post_shield_invuln_time)
		return

	# Sin escudo e invulnerabilidad: mueres (original)
	hide()
	hit.emit()
	$CollisionShape2D.set_deferred(&"disabled", true)
