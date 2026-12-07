extends Creature

class_name Enemy_base

const dammage = 1.0
const SPEED = 80.0
const SPEED_WANDER = 60.0
var can_dammage = true
var wander_direction = Vector2.ZERO
var last_seen_pos = null
var wander_time = 0.0
var on_zone = false
var player = null
var cible = null
@onready var enemy_area_anim: AnimationPlayer = $enemy_area_anim
@onready var death_zone: Area2D = $death_zone
@onready var wake_up_zone: Area2D = $wake_up_zone
@onready var sprite : AnimatedSprite2D = $Enemy_base
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("enemy")
	add_to_group("saveable")
	await get_tree().physics_frame
	animation_controler()
	self.state = "Sleep"
func move_to(point):
	agent.target_position = point 
	var next = agent.get_next_path_position()
	self.velocity = SPEED * direction_4(next)
	
func animation_controler():
	
	var anim = state + "_" + direction if state not in ["Sleep","Dammage","Stun","Wake up","Go sleep"] else state
	self.sprite.play(anim)
	self.enemy_area_anim.play(direction)

func _on_dammaged(dammager)-> void:
	self.state = "Dammage"
	if dammager is Player:
		cible = dammager
	animation_controler()

func get_save_data() -> Dictionary:
	return {
		"health": self.health,
		"x": global_position.x, 
		"y": global_position.y,
		"state": "Sleep" if state in ["Go sleep","Stun","Sleep"] else "Idle"
	}
	
func load_save_data(d: Dictionary):
	self.global_position = Vector2(float(d["x"]), float(d["y"]))
	self.health = float(d["health"])
	self.state = d["state"]
	self.velocity = Vector2.ZERO
	self.cible = null
	self.last_seen_pos = null
	animation_controler()
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	check_wake_up()
	dps_controller()
	if state not in ["Sleep", "Wake up" ,"Go sleep","Stun"]:
		player_tracker(delta)
	else:
		velocity = Vector2.ZERO
	move_with_knockback(delta)


	
func player_tracker(delta):
	if cible != null and can_see(cible):
		if global_position.distance_to(cible.global_position) < 20.0:
			velocity = Vector2.ZERO
		last_seen_pos = cible.global_position
		velocity = SPEED  * direction_4(cible.global_position)
	elif last_seen_pos != null:
		if global_position.distance_to(last_seen_pos) < 5:
			last_seen_pos = null
		else:
			move_to(last_seen_pos)
	else:
		wander(delta)

func wander(delta):
	wander_time -= delta
	if wander_time <= 0.0:
		const DIR = [Vector2.DOWN, Vector2.UP , Vector2.LEFT , Vector2.RIGHT]
		wander_direction = DIR.pick_random()
		wander_time = 0.4
	velocity = SPEED_WANDER  * wander_direction
	
func dps_controller():
	if on_zone and can_dammage and state not in ["Sleep", "Wake up", "Go sleep","Dammage","Stun"] and player != null:
		can_dammage = false
		self.state = "Attack"
		player.take_dammage(dammage, "hand")
		await get_tree().create_timer(2.0).timeout
		can_dammage = true
		
func _on_death_zone_body_entered(body: Node2D) -> void:
	if body is Player:
		on_zone = true 
		player = body

func check_wake_up():
	if state in ["Wake up", "Go sleep", "Dammage"]:
		return
	for body in wake_up_zone.get_overlapping_bodies():
		if body is Player and can_see(body):
			if state == "Sleep":
				state = "Wake up"
				animation_controler()


func be_stun(time : float):
	state = "Stun"
	animation_controler()
	print(state)
	await get_tree().create_timer(time).timeout
	state = "Sleep"
	
	
func _on_wake_up_zone_body_exited(body: Node2D) -> void:
	if body is Player:
		cible = null
		last_seen_pos = body.global_position
		await get_tree().create_timer(8).timeout
		if cible == null:
			state = "Go sleep"
			animation_controler()


func _on_death_zone_body_exited(body: Node2D) -> void:
	if body is Player:
		on_zone = false
		player = null


func _on_enemy_base_animation_finished() -> void:
	if sprite.animation == "Wake up":
		state = "Idle"
		animation_controler()
	if sprite.animation == "Dammage":
		state = "Wake up"
		animation_controler()
	if sprite.animation == "Idle":
		state = "Idle"
		animation_controler()
	if sprite.animation == "Go sleep":
		state = "Sleep"
	if sprite.animation == "Attack":
		state = "Idle"
		animation_controler()



func _on_eyes_area_body_entered(body: Node2D) -> void:
	if body is Player:
		cible = body


func _on_wake_up_zone_body_entered(body: Node2D) -> void:
	if body is Player and state == "Sleep" and can_see(body):
		state = "Wake up"
		animation_controler()
