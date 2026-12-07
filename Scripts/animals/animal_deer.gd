extends Creature

class_name Deer

const hunger_decay = 0.099
var hunger = 100.0
var flee_timer = 0.0
var walk_ready = true
var food_target = null # verify before eating the bus is existing
var sleep_timer := randf_range(60.0, 120.0)  # before nexsleep
const SLEEP_DURATION = 60.0
var chasser = null
var stop_timer := randf_range(3.0, 6.0)
var escaping = false
var speed = 100
var escape_speed = 150
var target = null
var going_to_eat =false
var walking = false
var near_food = []
@onready var wake_up_zone: Area2D = $wake_up_zone
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	await get_tree().physics_frame
	self.add_to_group("saveable")
	self.health = 15.0
	self.state = "Sleep"
	

func animation_controller():
	var anim = state + "_" + direction
	if animated_sprite_2d.sprite_frames.has_animation(anim) and animated_sprite_2d.animation != anim:
		animated_sprite_2d.play(anim)
		animation_player.play(anim)
		
func be_stun(time : float):
	state = "Stun"
	animation_controller()
	print(state)
	await get_tree().create_timer(time).timeout
	state = "Sleep"
	
func check_wake_up():
	if state in ["Wake_up", "Go_sleep", "Dammage","Escape", "Idle"]:
		return
	for body in wake_up_zone.get_overlapping_bodies():
		if (body is Player or body.is_in_group("enemy") or body.is_in_group("aggresive_animals") or body.is_in_group("human")) and can_see(body):
			if state == "Sleep":
				state = "Wake_up"
				animation_controller()
				
				
func _physics_process(delta: float) -> void:
	move_with_knockback(delta)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	hunger = clampf(hunger - hunger_decay * delta,0.0,100.0)
	if state == "Sleep" :
		velocity = Vector2.ZERO
		sleep_timer -= delta
		if sleep_timer <= 0.0 and not self.escaping:
			state = "Idle"
			sleep_timer = randf_range(30.0, 90.0)  # prochain réveil -> prochaine sieste
	else:
		sleep_timer -= delta
		if sleep_timer <= 0.0 and not escaping:
			state = "Go_sleep"
			sleep_timer = SLEEP_DURATION
	check_wake_up()
	behavior_controller(delta)
	animation_controller()
	

func behavior_controller(delta):
	if state in ["Sleep", "Wake_up", "Go_sleep", "Eat", "Dammage"]:
		velocity = Vector2.ZERO
		return 
	# to start going somehere but with pauses
	if !walk_ready:
		stop_timer -= delta
		if stop_timer <= 0:
			stop_timer = randf_range(1.0, 7.0)
			self.walk_ready = true
	if self.escaping and (not is_instance_valid(chasser)  or self.global_position.distance_to(chasser.global_position) > 250.0):
		self.escaping = false
		self.chasser = false 
		self.state = "Idle"
		self.target = null
	if self.escaping and self.chasser !=null:
		state = "Escape"
		going_to_eat = false
		flee_timer -= delta
		if flee_timer <= 0.0 or target == null:
			target = pick_flee_point(chasser.global_position)
			flee_timer = 0.4
			
	elif state != "Run" and self.walk_ready:
		var offset = Vector2(randf_range(-300,300),randf_range(-300,300))
		target = global_position + offset
		state = "Run"
		
	var food = nearest(near_food)
	if state in ["Idle", "Run"] and hunger < 60 and food and not self.escaping and not self.going_to_eat:
			state = "Run"
			food_target = food 
			target = food.global_position
			going_to_eat = true
	if target== null:
		velocity = Vector2.ZERO
		return
		
	var arrived = move_straight(target, escape_speed if self.escaping else self.speed)
	if not arrived:
		return
	target = null 
	if self.escaping:
		return 
	self.walk_ready = false
	self.state = "Idle"
	if going_to_eat:
		if is_instance_valid(food_target) and food_target in near_food:
			state = "Eat"
			hunger = clampf(hunger + 40, 0.0, 100.0)
		going_to_eat = false
		food_target = null
	


func nearest(candidates: Array):
	var _nearest = null
	var best_dist = INF
	for c in candidates:
		if not is_instance_valid(c):
			continue
		var d =  self.global_position.distance_squared_to(c.global_position)
		if d < best_dist:
			best_dist = d
			_nearest = c
	return _nearest
		

func _on_dammaged(dammager) -> void :
	self.state = "Dammage"
	self.food_target = null
	self.going_to_eat = false
	self.chasser = dammager
	self.escaping = dammager != null

func get_save_data()-> Dictionary:
	return {
		"x": global_position.x,
		"y": global_position.y,
		"health": self.health,
		"hunger": self.hunger,
		"state": "Sleep" if state in ["Go_sleep", "Wake_up", "Stun", "Sleep"] else "Idle"
	}
func load_save_data(d:Dictionary)-> void:
	self.state = d["state"]
	self.hunger = d["hunger"]
	self.global_position.x = d["x"]
	self.global_position.y = d["y"]
	self.health = d["health"]
	self.escaping = false
	self.food_target  = null
	self.chasser = null
	self.going_to_eat = false
	self.walk_ready = true 
	self.velocity = Vector2.ZERO
	self.target = null
	
func _on_area_2d_body_entered(body: Node2D) -> void:
	if self.state != "Dammage" and body is Player or body.is_in_group("enemy") or body.is_in_group("aggresive_animals") or body.is_in_group("human"):
		self.escaping = true 
		self.state = "Escape"
		self.chasser = body
		self.going_to_eat = false
		self.food_target = null
		

func _on_interac_area_area_shape_entered(_area_rid: RID, area: Area2D, _area_shape_index: int, _local_shape_index: int) -> void:
	if area.is_in_group("food_bush"):
		near_food.append(area)


func _on_interac_area_area_shape_exited(_area_rid: RID, area: Area2D, _area_shape_index: int, _local_shape_index: int) -> void:
	if area.is_in_group("food_bush"):
		near_food.erase(area)


func _on_wake_up_zone_body_entered(body: Node2D) -> void:
	if (body.is_in_group("enemy") or body.is_in_group("aggresive_animals") or body.is_in_group("human")) and state == "Sleep":
		self.state = "Wake_up"


func _on_animated_sprite_2d_animation_finished() -> void:
	if state == "Wake_up":
		state = "Idle"
	elif state == "Go_sleep":
		state = "Sleep"
	elif state == "Eat":
		state = "Idle"
	elif state == "Dammage":
		self.state = "Escape"


func _on_area_2d_body_exited(body: Node2D) -> void:
		if body is Player or body.is_in_group("enemy") or body.is_in_group("aggresive_animals") or body.is_in_group("human"):
			self.escaping = false
			self.state = "Idle"
			self.chasser = null
			self.target = null
			self.going_to_eat = false
			self.food_target = null
			self.sleep_timer = randf_range(30.0, 90.0)
