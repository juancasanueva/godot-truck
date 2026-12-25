class_name Drivetrain
extends RefCounted
## A small diesel and an automatic box: turns the pedal and wheel speed into torque.

const IDLE := 720.0
const REDLINE := 3400.0
## First and reverse are long, so that the truck pulls away gently. The higher gears are strong enough to be
## much too fast for the hills, which is why nobody can just hold the gas.
const RATIOS := [3.7, 3.1, 1.95, 1.3]
const REVERSE := 3.3
const FINAL := 6.2
const PEAK_TORQUE := 520.0
const SHIFT_TIME := 0.28

var rpm := IDLE
var gear := 1
var _shift := 0.0


## `pedal` is -1 (brake or reverse) to 1. `spin` is the driven wheels' speed in rad/s.
func step(pedal: float, spin: float, dt: float) -> void:
	_shift = maxf(_shift - dt, 0.0)
	if pedal < -0.05 and spin < 1.2:
		gear = -1
	elif gear < 0 and (pedal > 0.05 or spin > 1.2):
		gear = 1
	var coupled := absf(spin) * _ratio() * 60.0 / TAU
	# The converter slips when the wheels are slow.
	var wanted := maxf(coupled, IDLE + absf(pedal) * (1150.0 if gear != 0 else 2000.0))
	if _shift > 0.0:
		wanted *= 0.82
	rpm = minf(lerpf(rpm, wanted, 1.0 - exp(-9.0 * dt)), REDLINE)
	if gear > 0 and _shift <= 0.0:
		if coupled > 2750.0 and gear < RATIOS.size():
			gear += 1
			_shift = SHIFT_TIME
		elif gear > 1 and coupled < 1250.0:
			gear -= 1
			_shift = SHIFT_TIME * 0.5


## Torque for all the driven wheels together, in N·m.
func wheel_torque(pedal: float) -> float:
	if gear > 0 and pedal <= 0.0 or gear < 0 and pedal >= 0.0:
		return 0.0
	var x := rpm / REDLINE
	var curve := clampf(0.62 + 1.5 * x - 1.45 * x * x, 0.0, 1.0)
	if rpm >= REDLINE - 5.0:
		curve *= 0.15
	if _shift > 0.0:
		curve *= 0.35
	return pedal * PEAK_TORQUE * curve * _ratio() * 0.9


func _ratio() -> float:
	return (REVERSE if gear < 0 else RATIOS[gear - 1]) * FINAL
