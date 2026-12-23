extends Node
## The game: menus, the haul being driven, and what happens at its end.

enum {MENU, READY, RUN, DONE, PAUSED}

const SAVE := "user://rind.cfg"
## Pictures are worked out at about this many million pixels, then sharpened up to the window.
const PIXELS := [0.75, 1.25, 4.0]
const QUALITIES := ["Light", "Balanced", "Full"]

var state := MENU
var haul: Haul
var noise: Racket
var hud := Hud.new()
var post := Post.new()
var slip := Slip.new()
var after := Post.new()
var curtain := ColorRect.new()
var waiting := Label.new()
var music := AudioStreamPlayer.new()
var saved := ConfigFile.new()
var quality := 1
var view := Eye.SIDE
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	saved.load(SAVE)
	quality = clampi(saved.get_value("game", "quality", 1), 0, 2)
	view = saved.get_value("game", "camera", Eye.SIDE)
	AudioServer.set_bus_mute(0, saved.get_value("game", "muted", false))
	Keys.bind()
	var layer := CanvasLayer.new()
	add_child(layer)
	for c: Control in [hud, post, slip, after, curtain]:
		layer.add_child(c)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.color = Color(0.055, 0.065, 0.075)
	waiting.add_theme_font_override("font", Ink.bold)
	waiting.add_theme_font_size_override("font_size", 64)
	waiting.add_theme_color_override("font_color", Ink.CREAM)
	waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	waiting.offset_left = 90
	curtain.add_child(waiting)
	add_child(music)
	music.stream = load("res://sound/call.ogg")
	music.stream.loop = true
	music.volume_db = -11.0
	noise = Racket.new()
	add_child(noise)
	slip.stamped.connect(func() -> void: noise.hit("wood0", 0.9, 0.8))
	get_viewport().size_changed.connect(_fit)
	_fit()
	hud.hide()
	slip.hide()
	after.hide()
	post.hide()
	await _load(clampi(saved.get_value("game", "last", 0), 0, Hauls.ALL.size() - 1))
	_menu()


func _fit() -> void:
	var v := get_viewport()
	var window := Vector2(v.size)
	var share := sqrt(PIXELS[quality] * 1e6 / maxf(window.x * window.y, 1.0))
	v.scaling_3d_scale = clampf(share, 0.4, 1.0)
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if share < 0.97 else Viewport.SCALING_3D_MODE_BILINEAR
	v.use_taa = true
	v.fsr_sharpness = 0.2
	var size := v.get_visible_rect().size
	post.position = Vector2(86, 74)
	slip.position = Vector2(size.x - Slip.PAPER.x - 110, (size.y - Slip.PAPER.y) * 0.5 - 30)
	after.position = Vector2(86, 74)


func _load(index: int) -> void:
	_busy = true
	waiting.text = Hauls.ALL[index].name
	curtain.modulate.a = 1.0
	curtain.show()
	for i in 3:
		await get_tree().process_frame
	if haul:
		haul.queue_free()
		noise.haul = null
		await get_tree().process_frame
	haul = Haul.new()
	haul.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(haul)
	haul.build(index, quality)
	haul.ended.connect(_on_ended)
	hud.watch(haul)
	noise.follow(haul)
	saved.set_value("game", "last", index)
	for i in 4:
		await get_tree().process_frame
	var fade := create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, 0.7)
	fade.tween_callback(curtain.hide)
	_busy = false


func _sign(title: String, note: String, side: String, wide: float, act: Callable) -> Sign:
	var s := Sign.make(title, note, side, wide)
	s.pressed.connect(func() -> void:
		if not _busy:
			noise.hit("click", 0.7)
			act.call())
	s.focus_entered.connect(func() -> void: noise.hit("click", 0.25, 1.35))
	if note == "":
		s.paint = Color(0.93, 0.925, 0.90)
	return s


func _menu() -> void:
	state = MENU
	get_tree().paused = false
	hud.hide()
	slip.hide()
	after.hide()
	haul.reset()
	_rewire()
	haul.eye.mode = Eye.SHOW
	haul.eye.snap()
	if not music.playing:
		music.play()
	var signs: Array[Sign] = []
	for i in Hauls.ALL.size():
		var h: Dictionary = Hauls.ALL[i]
		var s := _sign(h.name, h.place, "%d m" % int(RouteProfile.new(h.sections, h.seed, h.rough).length), 500, _go.bind(i))
		s.medal = saved.get_value(h.name, "medal", 0)
		signs.append(s)
	signs.append(_sign("Picture: " + QUALITIES[quality], "", "", 290, _change_quality))
	signs.append(_sign("Sound: " + ("off" if AudioServer.is_bus_mute(0) else "on"), "", "", 290, _change_sound))
	signs.append(_sign("Quit", "", "", 290, func() -> void: get_tree().quit()))
	post.fill("Runaway Rind", signs)
	post.show()
	signs[haul.index].grab_focus()


func _change_quality() -> void:
	quality = (quality + 1) % 3
	_store("quality", quality)
	_fit()
	post.hide()
	await _load(haul.index)
	_menu()
	(post.get_child(post.get_child_count() - 3) as Sign).grab_focus()


func _change_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_store("muted", AudioServer.is_bus_mute(0))
	for c in post.get_children() + after.get_children():
		if c is Sign and c.title.begins_with("Sound"):
			c.title = "Sound: " + ("off" if AudioServer.is_bus_mute(0) else "on")
			c.queue_redraw()


func _store(key: String, value: Variant) -> void:
	saved.set_value("game", key, value)
	saved.save(SAVE)


func _go(index: int) -> void:
	post.hide()
	if index != haul.index:
		await _load(index)
	_line_up(false)


## Puts the truck at the start; the clock waits for the first touch of the pedal.
func _line_up(again: bool) -> void:
	get_tree().paused = false
	state = READY
	music.stop()
	slip.hide()
	after.hide()
	post.hide()
	if again:
		haul.eye.mode = view
	haul.reset()
	_rewire()
	haul.eye.mode = view
	hud.watch(haul)
	hud.hints = 1.0
	hud.show()


## A reset makes a new truck and load, so the sounds have to listen to those.
func _rewire() -> void:
	noise.follow(haul)


func _on_ended(delivered: bool, why: String) -> void:
	state = DONE
	var info := haul.info
	var medal := haul.cargo.manifest.medal(haul.time, info.par) if delivered else 0
	var score := haul.cargo.manifest.score(haul.time, info.par) if delivered else 0
	var best: bool = delivered and score > int(saved.get_value(info.name, "score", 0))
	if best:
		saved.set_value(info.name, "score", score)
	if medal > int(saved.get_value(info.name, "medal", 0)):
		saved.set_value(info.name, "medal", medal)
	saved.save(SAVE)
	noise.hit("delivered" if medal > 0 else "lost", 0.75)
	await get_tree().create_timer(1.1 if delivered else 1.6).timeout
	if state != DONE:
		return
	hud.hide()
	haul.eye.mode = Eye.END
	slip.show_note(haul, delivered, why, best)
	var signs: Array[Sign] = []
	if delivered and medal > 0 and haul.index + 1 < Hauls.ALL.size():
		signs.append(_sign("Next haul", Hauls.ALL[haul.index + 1].name, "", 400, _go.bind(haul.index + 1)))
	signs.append(_sign("Haul it again", haul.info.name, "", 400, _line_up.bind(true)))
	signs.append(_sign("All hauls", "", "", 290, _menu))
	after.fill("Delivered" if delivered else "Lost", signs)
	after.show()
	signs[0].grab_focus()


func _pause() -> void:
	if state == PAUSED:
		get_tree().paused = false
		state = RUN if haul.running else READY
		after.hide()
		hud.show()
		return
	state = PAUSED
	get_tree().paused = true
	var signs: Array[Sign] = [
		_sign("Carry on", haul.info.name, "", 400, _pause),
		_sign("Start again", "", "", 290, _line_up.bind(true)),
		_sign("Sound: " + ("off" if AudioServer.is_bus_mute(0) else "on"), "", "", 290, _change_sound),
		_sign("All hauls", "", "", 290, _menu),
	]
	after.fill("Paused", signs)
	after.show()
	signs[0].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or haul == null:
		return
	if event.is_action_pressed("full"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("mute"):
		_change_sound()
	elif event.is_action_pressed("back"):
		if state in [READY, RUN, PAUSED]:
			_pause()
		elif state == DONE:
			_menu()
	elif event.is_action_pressed("again") and state in [READY, RUN, DONE]:
		_line_up(true)
	elif event.is_action_pressed("camera") and state in [READY, RUN]:
		view = Eye.CHASE if view == Eye.SIDE else Eye.SIDE
		haul.eye.mode = view
		_store("camera", view)


func _physics_process(dt: float) -> void:
	if haul == null or _busy or state not in [READY, RUN]:
		return
	var pedal := Input.get_action_strength("drive") - Input.get_action_strength("brake")
	if state == READY and pedal > 0.1:
		state = RUN
		haul.start()
	if state == RUN:
		hud.hints = maxf(hud.hints - dt * 0.35, 0.0)
	haul.steer(pedal, Input.get_action_strength("lean_back") - Input.get_action_strength("lean_front"))
