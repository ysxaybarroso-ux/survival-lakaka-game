extends CharacterBody2D
class_name Creature 

var health = 10.0
var axis ="x"
var direction = "right"
var state = "Sleep"
var knockback = Vector2.ZERO
@export var sensibility : Dictionary[String,bool] 
const KNOCKBACK_DECAY := 600.0
const COLLISION_DECAY := 600.0
const DIST_ARRIVE = 6
@export var weight : float = 1.0
@onready var agent: NavigationAgent2D = get_node_or_null("NavigationAgent2D")
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func move_to_point(point : Vector2 , speed: float)-> bool:
	if agent == null:
		return move_straight(point , speed)
	if agent.target_position != point:
		agent.target_position = point
	if agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return true
	velocity = speed * direction_4(agent.get_next_path_position())
	return false
	
func move_straight(point : Vector2, speed: float) -> bool:
	if self.global_position.distance_to(point) < DIST_ARRIVE:
		velocity = Vector2.ZERO
		return true
	velocity = speed * direction_4(point)
	return false
	
# return the real distance you have to do with the wall evitate
func path_length(map :RID, from : Vector2, to : Vector2) ->float:
	var path = NavigationServer2D.map_get_path(map , from , to ,true)
	var length = 0.0
	for i in range(1,path.size()):
		length  +=  path[i -1].distance_to(path[i])
	return length
	
func pick_flee_point(threat : Vector2, dist:= 120)-> Vector2:
	# no agent to escape the best you can "just keep running david"
	if agent == null:
		return global_position + (global_position - threat).normalized() * dist
	var map = agent.get_navigation_map()
	var best = global_position 
	var best_score = -INF
	for dir in [Vector2.UP, Vector2.RIGHT, Vector2.LEFT,Vector2.DOWN]:
		#the 4 points the 4 solution to escape
		var wanted = NavigationServer2D.map_get_closest_point(map, global_position + dir * dist)
		
		var deer_len = path_length(map, global_position, wanted )
		if deer_len < DIST_ARRIVE: #useless point beh
			continue
		#deer turnaround for obstacle dodging
		var detour = deer_len - global_position.distance_to(wanted)
		
		var threat_len = path_length(map, threat, wanted)
		
		var score = threat_len - detour*2
		if score > best_score:
			best_score = score
			best = wanted
	return best
	

	
func take_dammage(amount: float , punch_effect : int,dir: Vector2, dammager = null):
	if self.state not in ["Dammage"]:
		self.health -=amount
		#calculate the effect of the knokback
		knockback = dir * punch_effect * 100 
		if self.health <= 0:
			SaveManager.dead_nodes.append(str(get_path()))
			self.queue_free()
			return
		_on_dammaged(dammager)
	else:
		pass

func move_with_knockback(delta) ->void:
	var walk = velocity 
	knockback = knockback.limit_length(120.0)
	var control =  clampf( 1 - self.knockback.length()  , 0.0 , 1.0)
	velocity = walk* control + knockback 
	move_and_slide()
	# move and then calculate the knockback
	for i in get_slide_collision_count():
		var other = get_slide_collision(i).get_collider()
		if other is Creature and other.weight < self.weight:
			var push = (other.global_position - self.global_position).normalized() *  40 *(self.weight - other.weight)
			other.knockback = (other.knockback + push).lenght_limit(120.0)
		if other is Player and other.player_stat["weight"] < self.weight:
			var push = (other.global_position - self.global_position).normalized() * 40 *(self.weight - other.player_stat["weight"])
			other.knockback = (other.knockback + push).limit_length(120.0)
	velocity = walk 
	knockback = knockback.move_toward(Vector2.ZERO,COLLISION_DECAY * delta)
		
#each creature as it's own reaction to dammage
func _on_dammaged(_dammager)-> void:
	pass
# force the 4 vector dirction 
func direction_4(target_pos: Vector2) -> Vector2:
	var diff = target_pos - global_position
	if abs(diff.x) < 4 and abs(diff.y) < 4:
		return Vector2.ZERO
	if axis == "x" and abs(diff.x) < 4:
		axis = "y"
	elif axis == "y" and abs(diff.y) < 4:
		axis = "x"
	if axis == "x":
		direction = "right" if diff.x > 0 else "left"
		return Vector2(sign(diff.x), 0)
	else:
		direction = "down" if diff.y > 0 else "up"
		return Vector2(0, sign(diff.y))

func can_see(t) -> bool:
	if t.in_bush > 0:
		return false
	var space = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(self.global_position,t.global_position)
	query.collision_mask = 2
	query.exclude = [self]
	var result = space.intersect_ray(query)
	return result.is_empty()
	
