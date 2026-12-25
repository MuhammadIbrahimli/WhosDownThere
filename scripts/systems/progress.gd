extends RefCounted
# What stays between visits on this computer: money from the flea market, gear, papers already read.

const REAL := "user://progress.cfg"
const TORCH := 1
const BOOTS := 2
const PACK := 4
const GOODS := [[TORCH, "GEAR_TORCH", 3000], [BOOTS, "GEAR_BOOTS", 4500], [PACK, "GEAR_PACK", 7000]]
static var money := 0
static var gear := 0
static var papers: Array = []
static var _loaded := false


static func _path() -> String:
	# Test scripts run as the main loop itself: they never touch the player's own savings.
	return "" if Engine.get_main_loop().get_script() else REAL


static func open() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if _path().is_empty() or file.load(_path()) != OK:
		return
	money = maxi(0, int(file.get_value("shelter", "money", 0)))
	gear = int(file.get_value("shelter", "gear", 0)) & (TORCH | BOOTS | PACK)
	var read: Variant = file.get_value("shelter", "papers", [])
	papers = read if read is Array else []


static func _save() -> void:
	if _path().is_empty():
		return
	var file := ConfigFile.new()
	file.set_value("shelter", "money", money)
	file.set_value("shelter", "gear", gear)
	file.set_value("shelter", "papers", papers)
	file.save(_path())


static func earn(amount: int) -> void:
	open()
	money += maxi(0, amount)
	_save()


static func buy(what: int) -> bool:
	open()
	for row: Array in GOODS:
		if row[0] == what and not gear & what and money >= row[2]:
			money -= row[2]
			gear |= what
			_save()
			return true
	return false


static func read(paper: String) -> void:
	open()
	if paper not in papers:
		papers.append(paper)
		_save()
