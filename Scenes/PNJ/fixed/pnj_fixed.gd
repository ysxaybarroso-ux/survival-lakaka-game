extends StaticBody2D

var text = ""
var ready_to_listen = false
var in_zone = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("interact") and ready_to_listen:
		launch_dialogue()


func launch_dialogue():
	pass
func _on_interact_area_body_entered(body: Node2D) -> void:
	if body is Player:
		in_zone = true

func _on_interact_area_body_exited(body: Node2D) -> void:
	if body is Player:
		in_zone = false
