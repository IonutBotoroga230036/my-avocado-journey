extends Node
## Counts what the player does. Autoload: Stats.add("throws"), Stats.best("highest", 12.0).
##
## Every chapter has its own list. Playing a chapter again replaces its list, starting over
## from a checkpoint does not. Everything is saved, so the whole journey can be shown at the
## end. To count something new: call Stats.add("anything") and add a line to Story.RECEIPT.

var chapter := 0
var now := {}
var run := {}  ## an overripe run is its own little journey, and it is not saved


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


## Called when a chapter really begins, not when it restarts after losing.
func begin(number: int) -> void:
	chapter = number
	now = {}


## Goes on counting where he stopped last time.
func resume(number: int) -> void:
	chapter = number
	now = Save.all_stats().get(number, {})


func add(what: String, amount := 1.0) -> void:
	now[what] = float(now.get(what, 0.0)) + amount


## Keeps the highest value seen.
func best(what: String, value: float) -> void:
	now[what] = maxf(float(now.get(what, -INF)), value)


## Writes this chapter's list to disk.
func keep() -> void:
	if chapter > 0 and Game.overripe:
		run[chapter] = now.duplicate()
	elif chapter > 0:
		Save.write_stats(chapter, now)


## All chapters added up.
func journey() -> Dictionary:
	var sum := {}
	var parts: Dictionary = run.duplicate() if Game.overripe else Save.all_stats()
	if chapter > 0:
		parts[chapter] = now
	for number: int in parts:
		for what: String in parts[number]:
			var v := float(parts[number][what])
			if what == "highest":
				sum[what] = maxf(float(sum.get(what, 0.0)), v)
			elif what == "freshness":
				sum[what] = v if number == parts.keys().max() else float(sum.get(what, v))
			else:
				sum[what] = float(sum.get(what, 0.0)) + v
	return sum


## What kind of avocado was that? Picks the title whose numbers stand out most.
func verdict(list: Dictionary) -> Array:
	var minutes := maxf(float(list.get("time", 60.0)) / 60.0, 0.5)
	var pick: Array = Story.TITLES[-1]
	var most := 1.0
	for title: Array in Story.TITLES:
		if title.size() < 4:
			continue
		var amount := float(list.get(title[2], 0.0))
		var score := amount / (float(title[3]) * minutes)
		if score > most:
			most = score
			pick = title
	return pick
