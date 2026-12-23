extends SceneTree


func _init() -> void:
	var t := Check.new()
	var d := Drivetrain.new()
	t.near(d.rpm, Drivetrain.IDLE, 1.0, "idles")
	for i in 120:
		d.step(1.0, 0.0, 1.0 / 120)
	t.that(d.rpm > Drivetrain.IDLE + 200.0, "revs under load")
	t.that(d.wheel_torque(1.0) > 0.0, "pulls forward")
	t.that(d.gear == 1, "stays in first when stopped")
	for i in 600:
		d.step(1.0, minf(i * 0.08, 30.0), 1.0 / 120)
	t.that(d.gear == Drivetrain.RATIOS.size(), "reaches top gear")
	t.that(d.rpm <= Drivetrain.REDLINE, "never over the redline")
	var top := d.wheel_torque(1.0)
	for i in 600:
		d.step(0.0, maxf(30.0 - i * 0.1, 0.0), 1.0 / 120)
	t.that(d.gear == 1, "changes back down")
	t.that(d.wheel_torque(1.0) > top, "low gear pulls harder")
	d.step(-1.0, 0.0, 1.0 / 120)
	t.that(d.gear == -1 and d.wheel_torque(-1.0) < 0.0, "reverses from a stop")
	for i in 4:
		d.step(-1.0, 20.0, 1.0 / 120)
	t.that(d.gear > 0 and d.wheel_torque(-1.0) == 0.0, "never reverses while rolling forward")
	t.finish(self)
