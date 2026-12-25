class_name Pilot
extends RefCounted
## How the automatic drivers of the tests and tools hold a truck: level with the road, and in the air
## with the slope it is going to land on.

const LOOK_AHEAD := 0.25


## How far to lean, from -1 (nose down) to 1.
static func lean(road: RouteProfile, truck: Truck) -> float:
	var aim := road.slope(truck.landing() if truck.airborne > 0.05 else truck.global_position.x + truck.speed * LOOK_AHEAD)
	return clampf((atan(aim) - truck.global_rotation.z) * 2.4 - truck.angular_velocity.z * 0.5, -1.0, 1.0)
