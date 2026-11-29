class_name SettlementClock
extends RefCounted

const SPEEDS := [0,1,2,4]
var accumulator := 0.0
var frequency := 5.0
var speed := 1


func frame(delta: float) -> int:
	accumulator += minf(delta,.25)*speed*frequency
	var count := mini(int(accumulator),8)
	accumulator -= count
	return count
