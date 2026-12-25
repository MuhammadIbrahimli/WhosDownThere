extends Node

const Item = preload("res://scripts/items/case.gd")
const CAPACITY := 8
const LARGE := 12
var items: Array[Item] = []
var departed: bool = false
var finished: bool = false
@onready var players: Node3D = $"../Players"


func _ready() -> void:
	for child: Node in get_parent().get_children():
		if child is Item:
			items.append(child)
			child.impacted.connect($"../NoiseSystem".impact)
	$"../NoiseSystem".runner_caught.connect(drop_top)


func reset() -> void:
	departed = false
	finished = false
	for item: Item in items:
		item.reset()


func inventory(id: int) -> Array[Item]:
	var bag: Array[Item] = []
	for item: Item in items:
		if item.holder_id == id:
			bag.append(item)
	bag.sort_custom(func(a: Item, b: Item) -> bool: return a.slot < b.slot)
	return bag


func capacity(id: int) -> int:
	# A bigger backpack is bought between visits.
	var player := players.get_node_or_null(str(id))
	return LARGE if player and player.get("gear") & 4 else CAPACITY


func drop_top(id: int) -> void:
	var bag := inventory(id)
	if not bag.is_empty():
		var top: Item = bag.pop_back()
		top.release()


func disconnect_player(id: int) -> void:
	var bag := inventory(id)
	for item: Item in bag:
		var scatter := Vector3.RIGHT.rotated(Vector3.UP, item.slot * PI / 2.0)
		item.release()
		item.velocity = scatter * 0.85


func target(player: CharacterBody3D) -> Item:
	for item: Item in items:
		if item.can_pick_up(player):
			return item
	return null


func trade_bread(player: CharacterBody3D) -> bool:
	var battery: Item = $"../battery"
	var bag := inventory(player.get("peer_id"))
	if finished or not multiplayer.is_server() or not battery.reserved or bag.size() >= capacity(player.get("peer_id")):
		return false
	if $"../NoiseSystem".food_position != Vector3.ZERO:
		return false
	battery.slot = bag.size() + 1
	battery.carry(player)
	return true


func consume(item: Item) -> void:
	# A part that went back where it belongs.
	var id := item.holder_id
	item.release()
	item.reserved = true
	_close_ranks(id)


func reveal(id: String, at: Vector3) -> void:
	var item: Item = get_node("../" + id)
	item.position = at
	item.velocity = Vector3.ZERO
	item.reserved = false


func take_out(player: CharacterBody3D, index: int) -> void:
	# Put one chosen thing from the backpack down at one's feet.
	var bag := inventory(player.get("peer_id"))
	if finished or not multiplayer.is_server() or index < 0 or index >= bag.size():
		return
	bag[index].put_down(player)
	_close_ranks(player.get("peer_id"))


func _close_ranks(id: int) -> void:
	var bag := inventory(id)
	for i: int in bag.size():
		bag[i].slot = i + 1


func interact(player: CharacterBody3D, dropping: bool) -> void:
	if finished or not multiplayer.is_server():
		return
	var bag := inventory(player.get("peer_id"))
	if dropping:
		if bag.is_empty():
			$"../NoiseSystem".offer_food(player)
		else:
			var top: Item = bag.pop_back()
			top.handle_action(player, true)
		return
	if bag.size() >= capacity(player.get("peer_id")):
		return
	var item := target(player)
	if item:
		item.handle_action(player, false)
		if item.holder_id == player.get("peer_id"):
			item.slot = bag.size() + 1


func in_camp(player: CharacterBody3D) -> bool:
	return player.position.z >= 43.0 and player.position.y >= 3.95


func can_finish() -> bool:
	if finished or not departed or players.get_child_count() == 0:
		return false
	for player: CharacterBody3D in players.get_children():
		if not in_camp(player):
			return false
	return true


func _physics_process(_delta: float) -> void:
	if finished or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	for player: CharacterBody3D in players.get_children():
		if player.position.y < 1.5:
			departed = true
			if player.position.z < 41.0:
				$"../Boys".remark(player.get("peer_id"), "BOY_COLD", 1.0)
		if departed and in_camp(player):
			if players.get_child_count() > 1 and can_finish():
				$"../Boys".remark(player.get("peer_id"), "BOY_UP", 1.5)
			for item: Item in inventory(player.get("peer_id")):
				item.banked = true
				item.release()


func receipt() -> Dictionary:
	var rows: Dictionary = {}
	for item: Item in items:
		if item.banked:
			rows[item.definition.title] = int(rows.get(item.definition.title, 0)) + item.value()
	rows.merge($"../Haul".rows())
	return rows


func settle() -> Dictionary:
	if not multiplayer.is_server() or not can_finish():
		return {}
	_physics_process(0)
	finished = true
	var rows := receipt()
	var total := 0
	for price: int in rows.values():
		total += price
	var report := {"items": rows, "total": total, "wake": $"../NoiseSystem".wake_cause, "crew": players.get_child_count(),
		"power": $"../Things".power, "door": $"../Things".door_open, "drained": $"../Works".drained, "tag": $"../Works".tag_back, "talked": $"../NoiseSystem".talk.asked.size()}
	report.merge($"../Extra".outcome())
	return report
