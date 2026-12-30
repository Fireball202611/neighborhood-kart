extends CharacterBody3D
class_name KartController
## Arcade kart controller for Neighborhood Kart (Godot 4.8).
## Landscape auto-accelerate, drift spark tiers, real elevation slope response, and all-roads free driving.

signal boost_triggered(tier: int)
signal item_used(kind: String)

@export var max_speed_mps: float = 29.0
@export var auto_accelerate: bool = true
@export var is_rain: bool = false

var speed: float = 0.0
var yaw: float = 0.0
var drifting: bool = false
var drift_dir: float = 0.0
var drift_charge: float = 0.0
var boost_timer: float = 0.0
var held_item: String = ""
var on_asphalt: bool = true
var grade_pct: float = 0.0

func _physics_process(delta: float) -> void:
	var steer_in := Input.get_axis("steer_left", "steer_right")
	var drift_held := Input.is_action_pressed("drift")

	if drift_held and speed > 10.0 and absf(steer_in) > 0.1 and not drifting:
		drifting = true
		drift_dir = signf(steer_in)
		drift_charge = 0.0
	elif (not drift_held or speed < 6.0) and drifting:
		if drift_charge > 1.7:
			boost_timer = 1.15
			emit_signal("boost_triggered", 2)
		elif drift_charge > 0.8:
			boost_timer = 0.65
			emit_signal("boost_triggered", 1)
		drifting = false
		drift_dir = 0.0
		drift_charge = 0.0

	if drifting:
		drift_charge += delta * (1.25 if is_rain else 1.0)

	var turn_rate := (drift_dir * 1.25 + steer_in * 0.95) if drifting else (steer_in * 1.75)
	var speed_factor := clampf(speed / 12.0, 0.25, 1.0)
	yaw += turn_rate * speed_factor * delta * (1.12 if is_rain else 1.0)
	rotation.y = -yaw + PI * 0.5

	var target_top := max_speed_mps * (1.0 if on_asphalt else 0.72)
	if boost_timer > 0.0:
		boost_timer -= delta
		target_top *= 1.38
	target_top = clampf(target_top - (grade_pct / 100.0) * 18.0, 8.0, 44.0)

	if auto_accelerate:
		var accel := (32.0 if boost_timer > 0.0 else 18.0) * (1.0 if on_asphalt else 0.65)
		speed = lerpf(speed, target_top, clampf((accel / 30.0) * delta, 0.0, 1.0))
	else:
		speed *= pow(0.28, delta)

	var forward := Vector3(cos(yaw), 0.0, sin(yaw))
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	move_and_slide()

func trigger_item() -> void:
	if held_item.is_empty():
		return
	var kind := held_item
	held_item = ""
	if kind == "coffee":
		boost_timer = 1.45
	emit_signal("item_used", kind)
