extends CharacterBody2D

class_name Player
@onready var health_bar: TextureProgressBar = $Health_bar
@onready var health_bar_anim: AnimatedSprite2D = $Health_bar/AnimatedSprite2D
@onready var thirst_bar: TextureProgressBar = $lives_bars/ThirstBar
@onready var thirst_pivot: Node2D = $lives_bars/ThirstBar/Pivot
@onready var hunger_bar: TextureProgressBar = $lives_bars/HungerBar
@onready var hunger_pivot: Node2D = $lives_bars/HungerBar/Pivot
@onready var endurance_bar: TextureProgressBar = $Endurance_bar
@onready var hand_anim : AnimationPlayer = $player_hand_collision_anim
@onready var hand_pivot: Node2D = $hand_pivot
@onready var short_distance_area: Area2D = $equipement_area/short_distance
@onready var hand_sprite: Sprite2D = $hand_pivot/Sprite2D

var player_stat ={
"temperature":20,
"health": 10.0,
"endurance":10.0,
"endurance_max": 10.0,
"endurance_cible": 10.0, 
"thirst":100.0,
"thirst_cible":100.0,
"hunger": 100.0,
"hunger_cible": 100.0,
"horizontal_direction":"right",
"vertical_direction":"up",
"weight": 0.5,
}
var equipped_data : ItemData = null
var nearby_collectible = []
var is_freezing = false
var weapon_name := ""
var is_burning =  false
var DASH_DURATION = 0.5
var invincible_timer = 0.0
var dash_time = 0.0
var attack_time = 0.0
var dash_velocity = Vector2.ZERO
const dedraw_DELAY := 4.0 # i don't have the word do make the invise of draw
var dedraw_timer := 0.0
var attack_queue = false
var attack_count = 0 
const HUNGER_DECAY =  0.033
const THIRST_DECAY = 0.05
const knockback_DECAY = 600.0
const collision_DECAY := 600.0
const TEMPERATURE_DECAY = 0.7
var ENDURANCE_DECAY = 1.3
var knockback := Vector2.ZERO
var temperature_state: String = "mid"
const SPEED = 250.0
const DASH_SPEED = 450.0
var dash_consumption = 10.0
const jauge_speed = 5.0
const jauge_speed_endurance = 10.0
var short_distance_body =[]
var in_dash= false
var in_bush = 0
var weapon_suffix = ""
var state = "Idle"
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("player")
	InventoryManager.equipped_changed.connect(_on_equipped_changed)
	health_bar.max_value = player_stat["health"]
	health_bar.value = player_stat["health"]
	InventoryManager.item_used.connect(_on_item_used)
	InventoryManager.equipment_used.connect(_on_equipment_used)


func _on_equipped_changed(_slot : int)-> void:
	update_hand(InventoryManager.equipped_slot)


func get_body_anim_length(anim: String) -> float:
	var frames = animated_sprite_2d.sprite_frames
	if not frames.has_animation(anim):
		return 0.3
	var total = 0.0
	for i in frames.get_frame_count(anim):
		total += frames.get_frame_duration(anim, i)
	return total / frames.get_animation_speed(anim)
		
func start_action(new_state: String) -> void: #change state and attack time = the lenght of the anim
	self.state = new_state
	attack_time = get_body_anim_length(new_state + "_" + get_dir_name() + get_player_suffix())
	
		
func get_dir_name() -> String:
	if player_stat["vertical_direction"] != null:
		return player_stat["vertical_direction"]
	return player_stat["horizontal_direction"]
	
func get_player_suffix()-> String:
	if self.state == "Draw" or "Attack" in self.state:
		return "_" + weapon_name if weapon_name != "" else ""
	if weapon_suffix in ["", "2_hand_sword"]:
		return ""
	return "_" + weapon_suffix
	
func animation_player():
	var hand_suffix = "_" + self.weapon_suffix if self.weapon_suffix != "" else ""
	var hand_state = self.state if "Attack" not in self.state  and self.state != "Draw" else "Idle" 
		
	animated_sprite_2d.play(str(state ) + "_"  + str(get_dir_name()) + get_player_suffix())
	hand_anim.play(str(hand_state ) + "_"  + str(get_dir_name()) + str(hand_suffix))

func freeze_dammage(amount) -> void:
	player_stat["health"] -= amount 
	
	
func take_dammage(amount, type) -> void:
	if invincible_timer > 0.0:
		return
	invincible_timer = 1.0
	start_action("Dammage")
	player_stat["health"] -= amount
	health_bar.value = player_stat["health"]
	if player_stat["health"] <= 0:
		self.state = "Die_" + type
	elif player_stat["health"] <= 3:
		health_bar_anim.play("critic")
	elif player_stat["health"] <= 6:
		health_bar_anim.play("mid")
	elif player_stat["health"] >= 7:
		health_bar_anim.play("full")


func update_hand(i: int)-> void:
	var slot = null
	if i >= 0 and i < InventoryManager.hotbar_grid.get_child_count():
		slot = InventoryManager.hotbar_grid.get_child(i)
	if slot is InventorySlot and slot.item:
		hand_sprite.texture = slot.item.hand_icon
		weapon_suffix = "" if slot.item.weapon_type == "none" else slot.item.weapon_type
		equipped_data = slot.item.stack.data if slot.item.stack != null else null
		weapon_name = equipped_data.anim_name if equipped_data != null else ""
	else:
		hand_sprite.texture = null
		weapon_suffix = ""
		equipped_data =null
		weapon_name = ""
		
		
func get_save_data()-> Dictionary :
	var out = {"x": global_position.x, "y": global_position.y}
	for stat in player_stat:
		out[stat] = player_stat[stat]
	return out
	

func load_save_data(d: Dictionary) -> void:
	self.global_position = Vector2(float(d.get("x", global_position.x)), float(d.get("y", global_position.y)))
	for k in player_stat:
		if d.has(k):
			player_stat[k] = d[k]
	health_bar.value = player_stat["health"]
	

func _on_item_used(effect: String, amount: int) -> void:
	if effect == "Thirst":
		player_stat["thirst_cible"] = clampf(player_stat["thirst_cible"] + amount,0.00, 100.0)
	if effect == "Hunger": 
		player_stat["hunger_cible"] = clampf(player_stat["hunger_cible"] + amount,0.00, 100.0)


func _on_equipment_used(item_name:  String, effect: String, _effect_amount: int, _punch_effect: int):
	if  effect == "Stun":
		if item_name == "Taser":
			for body in short_distance_body:
				if body.sensibility["electricity"]:
					body.be_stun(_effect_amount)
				else:
					continue
	if effect == "sword":
		if item_name =="Katana":
			for body in short_distance_body:
				if body.sensibility["blunt"]:
					var knock_dir = short_distance_area.position.normalized()
					body.take_dammage(_effect_amount, _punch_effect, knock_dir, self)
					continue
					
					
func _physics_process(delta: float) -> void:
	if self.state in ["Draw","Dammage", "Attack1","Attack2", "Attack3", "Attack4", "Attack5"]:
		velocity = Vector2.ZERO
		animation_player()
		attack_time -= delta
		if attack_time <= 0.0:
			end_attack()
		return
	core_mouvement(delta)
	animation_player()
	
	
func end_attack()-> void:
	if attack_queue:
		attack_queue = false
		start_action("Attack1")
		return
	self.state = "Idle"
	self.attack_queue = false
	self.attack_count =0 
	self.dedraw_timer = dedraw_DELAY
	
	
func core_mouvement(delta):
	if player_stat["health"] <= 0:
		velocity = Vector2.ZERO
		animation_player()
		move_and_slide()
		return
	var direction_x := Input.get_axis("Left", "Right")
	var direction_y := Input.get_axis("Up", "Down")
	
	# Get the input direction and handle the movement/deceleration
	
	if Input.is_action_just_pressed("Dash") and not self.in_dash and player_stat["endurance"]  >= dash_consumption:
		self.state = "Dash"
		var dir = Vector2.ZERO
		if direction_x and not direction_y:
			dir = Vector2(direction_x , 0)
		elif direction_y and not direction_x:
			dir = Vector2(0, direction_y )
		elif not direction_x and not direction_y: #immobile
			if player_stat["vertical_direction"] == "up":
				dir = Vector2(0, -1)
			elif player_stat["vertical_direction"] == "down":
				dir = Vector2(0,1)
			elif player_stat["horizontal_direction"] == "right":
				dir = Vector2(1,0)
			else:
				dir = Vector2(-1,0)
		if dir != Vector2.ZERO:
			player_stat["endurance_cible"] -= dash_consumption
			self.in_dash = true
			dash_time = DASH_DURATION
			dash_velocity = dir * DASH_SPEED
			
	if self.in_dash: #dash cmpt
		velocity = dash_velocity
		dash_time -= delta
		if dash_time <= 0:
			self.in_dash = false
			self.state  ="Idle"
	else: # no dash so mouvement
		self.state  = "Run"
		if direction_x and !direction_y:
			self.velocity.x = direction_x * SPEED
		else:
			self.velocity.x = move_toward(velocity.x, 0, SPEED)
		if direction_y and !direction_x:
			self.velocity.y = direction_y * SPEED
		else:
			self.velocity.y = move_toward(velocity.y, 0, SPEED)
		if !direction_x and !direction_y:
			self.state  = "Idle"
	if direction_x < 0:
		self.short_distance_area.position = Vector2(-20,0.0)
		player_stat["horizontal_direction"] = "left"
	elif direction_x > 0 :
		self.short_distance_area.position = Vector2(20,0.0)
		player_stat["horizontal_direction"] = "right"
	elif not direction_x and direction_y:
		player_stat["horizontal_direction"] = null
		
	if direction_y < 0:
		player_stat["vertical_direction"] = "up"
		self.short_distance_area.position = Vector2(0.0,-16.0)
		
	elif direction_y > 0 :
		player_stat["vertical_direction"] = "down"
		self.short_distance_area.position = Vector2(0.0,11.2)
	elif not direction_y and direction_x:
		player_stat["vertical_direction"] = null
	move_with_knockback(delta)

func move_with_knockback(delta) -> void:
	var walk =velocity
	knockback = knockback.limit_length(120.0)
	var control =  clampf( 1 - self.knockback.length()  , 0.0 , 1.0)
	velocity = walk* control + knockback 
	move_and_slide()
	for i in get_slide_collision_count():
		var other = get_slide_collision(i).get_collider()
		if "knockback" in other and other.weight < player_stat["weight"]:
			var push = (other.global_position - self.global_position).normalized() * 40 *(player_stat["weight"] - other.weight)
			other.knockback = (other.knockback + push).limit_length(120.0)
	velocity = walk
	knockback = knockback.move_toward(Vector2.ZERO,delta *  collision_DECAY)
func _process(delta: float) -> void:
	
	if invincible_timer > 0.0:
		invincible_timer -= delta
		
	endurance_bar.max_value = player_stat["endurance_max"]
	
	player_stat["hunger"] = move_toward( player_stat["hunger"] ,player_stat["hunger_cible"], jauge_speed* delta)
	player_stat["thirst"] = move_toward(player_stat["thirst"], player_stat["thirst_cible"],jauge_speed * delta)
	player_stat["endurance"] = move_toward(player_stat["endurance"], player_stat["endurance_cible"], jauge_speed_endurance * delta)
	thirst_bar.value = player_stat["thirst"]
	thirst_pivot.rotation_degrees = player_stat["thirst"]/100 * 360
	hunger_bar.value = player_stat["hunger"]
	hunger_pivot.rotation_degrees = player_stat["hunger"]/100 * 360
	endurance_bar.value = player_stat["endurance"]
	

	player_stat["endurance_cible"] = clampf(player_stat["endurance_cible"] + ENDURANCE_DECAY * delta ,0.00, player_stat["endurance_max"])
	player_stat["thirst_cible"] = clampf(player_stat["thirst_cible"] - THIRST_DECAY * delta,0.0,100.0)
	player_stat["hunger_cible"] = clampf(player_stat["hunger_cible"] - HUNGER_DECAY * delta,0.0,100.0)
	 
	if Input.is_action_just_pressed("interact") and nearby_collectible and !InventoryManager.is_open and is_instance_valid(nearby_collectible[0]):
		InventoryManager.inventory.add_item_from_data(nearby_collectible[0])
	if Input.is_action_just_pressed("Attack") and !InventoryManager.is_open:
		attack()
		InventoryManager.use_equipped()
	for i in range(6):
		if Input.is_action_just_pressed("Slot_" + str(i + 1)):
			InventoryManager.equipped_slot = i
			InventoryManager.equipped_changed.emit(i)



func attack() -> void:
	if self.equipped_data == null:
		return
	if self.equipped_data.needs_draw and weapon_suffix != "":
		if self.state == "Draw" or "Attack" in self.state:
			self.attack_queue = true
			self.attack_count +=1
		if self.state != "Draw" and "Attack" not in self.state:
			start_action("Draw")
		
			
func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Items"):
		nearby_collectible.append(area)

func temperatureManager(delta):
	if player_stat["temperature"] <= -5:
		is_burning = false
		await get_tree().create_timer(4).timeout
		take_dammage(1,"freeze")
	if player_stat["temperature"] >= 45:
		is_freezing = false 
		await get_tree().create_timer(4).timeout
		take_dammage(1, "burn")
	if is_freezing:
		player_stat["temperature"] -= clampf(TEMPERATURE_DECAY * delta, -20,60)
	if is_burning:
		player_stat["temperature"] -=  clampf(TEMPERATURE_DECAY * delta,-20,60)
			

func _on_area_2d_area_exited(area: Area2D) -> void:
	if area.is_in_group("Items"):
		nearby_collectible.erase(area)


func _on_short_distance_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") or body.is_in_group("aggresive_animals") or body.is_in_group("saveable"):
		short_distance_body.append(body)


func _on_short_distance_body_exited(body: Node2D) -> void:
	if body.is_in_group("enemy") or body.is_in_group("aggresive_animals") or body.is_in_group("saveable"):
		short_distance_body.erase(body)
		
		


func _on_animated_sprite_2d_animation_finished() -> void:
	if "Die_" in animated_sprite_2d.animation:
		self.queue_free()
