extends RefCounted
# A few odd things per visit, far apart. Each waits for its own place and moment.

enum Event { NONE = 0, DOOR = 1, CUP = 2, STEPS = 4, KNOCK = 8, FIGURE = 16, BLINK = 32, PHONE = 64, DRAFT = 128, DISHES = 256, SPLASH = 512 }
const ALL := [Event.DOOR, Event.CUP, Event.STEPS, Event.KNOCK, Event.FIGURE, Event.BLINK, Event.PHONE, Event.DRAFT, Event.DISHES, Event.SPLASH]
const FIRST := 50.0
const PAUSE := 100.0
var pending: Array[int] = []
var quiet_until := FIRST


func _init(round_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = round_seed ^ 0x36a274
	var bag: Array = ALL.duplicate()
	for i: int in rng.randi_range(2, 3):
		pending.append(bag.pop_at(rng.randi_range(0, bag.size() - 1)))


func approach(now: float, possible: int, busy: bool) -> int:
	# possible: bits of events whose place and moment are right just now.
	if busy or now < quiet_until:
		return Event.NONE
	for event: int in pending:
		if possible & event:
			pending.erase(event)
			quiet_until = now + PAUSE
			return event
	return Event.NONE
