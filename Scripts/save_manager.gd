extends Node

const SAVE_PATH = "user://save.json"
var picked_items : Array = []
var dead_nodes = []

	
func save_game() -> void :
	var entities = {}
	for node in get_tree().get_nodes_in_group("saveable"):
		entities[str(node.get_path())] = node.get_save_data()
	var player = get_tree().get_first_node_in_group("player")
	var data = {
		"version": 1,
		"inventory": InventoryManager.get_save_data(),
		"player": player.get_save_data(),
		"world" : {"picked": picked_items, "dead": dead_nodes, "entities": entities}
		}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	print(" fichier sauvgarder ", ProjectSettings.globalize_path(SAVE_PATH)) # get the windows be like path
	
func load_game() -> void:
	if  not FileAccess.file_exists(SAVE_PATH):
		print("aucune sauvgarde bruh")
		return 
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if data == null :
		print("sauvegarde illisible")
	get_tree().reload_current_scene()
	await get_tree().process_frame
	await get_tree().process_frame
	apply_save(data)
	
func apply_save(data : Dictionary) -> void:
	InventoryManager.selected_item = null
	InventoryManager.selected_origin = null 
	InventoryManager.load_save_data(data.get("inventory", []))
	
	var player = get_tree().get_first_node_in_group("player")
	if player and data.has("player"):
		player.load_save_data(data["player"])
		player.update_hand(InventoryManager.equipped_slot)
	var world = data.get("world",{})
	picked_items = world["picked"]
	dead_nodes = world.get("dead", [])
	var entities = world.get("entities", {})
	for node in get_tree().get_nodes_in_group("Items")  :
		if str(node.get_path()) in picked_items: 
			node.queue_free()
	for node in get_tree().get_nodes_in_group("saveable"):
		var path = str(node.get_path())
		if path in dead_nodes:
			node.queue_free()
		elif entities.has(path):
			node.load_save_data(entities[path])
	print("chargé")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER:
			save_game()
		if event.keycode == KEY_F5:
			load_game()
