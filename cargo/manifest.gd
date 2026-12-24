class_name Manifest
extends RefCounted
## What left the dairy, what fell off or broke, and what the delivery is worth.

enum Medal {NONE, BRONZE, SILVER, GOLD}

const EACH := 100
const PER_SECOND := 5

var total: int
## What one piece on the note stands for, such as ten litres, and what it pays.
var unit := 1
var each := EACH
var _gone := {}
var _broken := {}


func _init(count: int, unit_ := 1, each_ := EACH) -> void:
	total = count
	unit = unit_
	each = each_


## So many of so many, in words.
func tell(part: int, all: int) -> String:
	return "%d of %d%s" % [part * unit, all * unit, " litres" if unit > 1 else ""]


func drop(item: int) -> void:
	_gone[item] = true


## Still in the truck perhaps, but nobody will pay for it.
func spoil(item: int) -> void:
	_gone[item] = true
	_broken[item] = true


func lost() -> int:
	return _gone.size()


func aboard() -> int:
	return total - _gone.size()


func medal(seconds: float, par: float) -> Medal:
	var share := aboard() / float(total)
	if share >= 0.9 and seconds <= par:
		return Medal.GOLD
	if share >= 0.7:
		return Medal.SILVER
	if share >= 0.34:
		return Medal.BRONZE
	return Medal.NONE


func score(seconds: float, par: float) -> int:
	return aboard() * each + int(maxf(par - seconds, 0.0)) * PER_SECOND


func fell(item: int) -> bool:
	return _gone.has(item)


func broken(item: int) -> bool:
	return _broken.has(item)
