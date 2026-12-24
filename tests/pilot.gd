class_name Pilot
extends RefCounted
## How the automatic drivers of the tests and tools hold a truck: level with the road, and in the air
## with the slope it is going to land on.

const LOOK_AHEAD := 0.25


## How far to lean, from -1 (nose down) to 1.
static func lean(road: RouteProfile, truck: Truck) -> float:
	var aim := road.slope(landing(road, truck) if truck.airborne > 0.05 else truck.global_position.x + truck.speed * LOOK_AHEAD)
	return clampf((atan(aim) - truck.global_rotation.z) * 2.4 - truck.angular_velocity.z * 0.5, -1.0, 1.0)


## Where along the road a truck in the air will come down.
static func landing(road: RouteProfile, truck: Truck) -> float:
	var at := truck.global_position
	var going := truck.linear_velocity
	for i in 80:
		at += going * 0.05
		going.y -= 9.8 * 0.05
		if at.y < road.height(at.x) + 0.1:
			break
	return at.x
